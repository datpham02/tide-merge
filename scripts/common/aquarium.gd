class_name Aquarium
extends RefCounted
## The rules of My Aquarium (m4-design.md sections 2.2 to 2.6, no scene, no
## sound): the catalogue of `data/aquarium.json`, the one-tap buy that also
## places and selects, placing from storage, moving, putting away, the
## backdrop, the placed limit, the trophy rule and the resident layout. It sits
## on an `Economy` (the coins) and its `ProgressStore` (the `[aquarium]`
## section, written by that store). Every action that the design lists as a
## save event saves the store before it returns. Nothing here touches a game
## rule, a score or a coin income (AC-20): the only number it changes is the
## balance, on a purchase.
##
## Positions are thousandths of the tank width (x) and height (y), as the
## store keeps them. A floor item stands on the sand: its y is `FLOOR_Y`
## whatever was asked. A trophy stands on the back row of the sand, smaller
## (SOU-267, Board 2026-12-24): its y is `aquarium_trophy_y` and it is drawn at
## `aquarium_trophy_scale` (`data/balance.json`). The UI turns these into pixels.

## What a tap on a card would do now (the states of 4.3).
enum CardState {
	BUYABLE, CANT_AFFORD, IN_STORAGE, ALL_OWNED, TANK_FULL,
	BACKDROP_ACTIVE, BACKDROP_OWNED, LOCKED_TROPHY, TROPHY_STORAGE, TROPHY_PLACED,
}

## What a tap on a card did.
enum Tap {
	BOUGHT_AND_PLACED, PLACED, BACKDROP_BOUGHT, BACKDROP_SET, TROPHY_PLACED, TROPHY_PUT_AWAY,
	TOO_POOR, TANK_IS_FULL, NOTHING, LOCKED, UNKNOWN,
}

const KIND_FLOOR: String = ProgressStore.KIND_FLOOR
const KIND_WATER: String = ProgressStore.KIND_WATER
const KIND_BACKDROP: String = ProgressStore.KIND_BACKDROP
## Draw layers back to front (2.2): water decor, trophies (the back row), floor
## decor. SOU-267 (Board 2026-12-24): was water, floor, trophies; the player's
## decor is now in front of the trophies.
const LAYER_WATER: int = 0
const LAYER_TROPHY: int = 1
const LAYER_FLOOR: int = 2

## The sand band is the bottom 13 % of the tank (2.2, 4.1); a floor item's
## pivot sits inside it.
const SAND_SHARE: float = 0.13
const SAND_TOP: int = 870
const FLOOR_Y: int = 950
## Water items are clamped inside the water: this far (thousandths of the
## tank height) per percent of their width, taken as half their height.
const WATER_HALF_HEIGHT_PER_WIDTH: float = 4.2
const WATER_DEFAULT_Y: int = 380
## Trophies and decor are placed at the x with the most room (steps of 10).
const FREE_X_STEP: int = 10
## The decor PNGs are drawn on a 512 px canvas, the item centred on x 256
## (`DecorArt`); a trophy's footprint is read from its opaque area.
const CANVAS_CENTRE_X: float = DecorArt.CANVAS * 0.5
## Number of tabs of the card strip (the six groups of the data file).
const TAB_TROPHIES: String = "trophies"
const TAB_BACKDROPS: String = "backdrops"
## A resident turns round over this long at a wall (2.3).
const TURN_S: float = 0.4

var economy: Economy
var store: ProgressStore
var balance: Balance

var _items: Dictionary = {}
var _order: Array[String] = []
var _groups: Array[Dictionary] = []
var _catalogue_path: String = ""


func _init(economy_in: Economy, catalogue_path: String = ProgressStore.CATALOGUE_PATH) -> void:
	economy = economy_in
	store = economy_in.store
	balance = economy_in.balance
	_catalogue_path = catalogue_path
	var data: Dictionary = load_catalogue(catalogue_path)
	for group: Variant in data.get("groups", []):
		_groups.append(group as Dictionary)
	for entry: Variant in data.get("items", []):
		var item: Dictionary = entry as Dictionary
		var item_id: String = String(item.get("id", ""))
		if item_id.is_empty() or _items.has(item_id):
			continue
		_items[item_id] = item
		_order.append(item_id)
	settle_trophy_row()


## The parsed `data/aquarium.json`; an empty dictionary when it cannot be read.
static func load_catalogue(path: String = ProgressStore.CATALOGUE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("Aquarium: no catalogue at %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_error("Aquarium: cannot read the catalogue %s" % path)
		return {}
	return parsed as Dictionary


## The trophy item of a tier (1 to 6) read straight from the catalogue, so the
## win overlay needs no `Aquarium`; empty for an unknown tier.
static func trophy_for_tier(tier: int, path: String = ProgressStore.CATALOGUE_PATH) -> Dictionary:
	for entry: Variant in load_catalogue(path).get("items", []):
		var item: Dictionary = entry as Dictionary
		if bool(item.get("trophy", false)) and int(item.get("tier", 0)) == tier:
			return item
	return {}


# --- Catalogue ---------------------------------------------------------------

## The six tabs in display order: {"id", "name"}.
func groups() -> Array[Dictionary]:
	return _groups.duplicate()


func has_item(item_id: String) -> bool:
	return _items.has(item_id)


## Every item id in file order.
func item_ids() -> Array[String]:
	return _order.duplicate()


func item(item_id: String) -> Dictionary:
	return (_items.get(item_id, {}) as Dictionary).duplicate()


func item_name(item_id: String) -> String:
	return String(_field(item_id, "name", ""))


func item_kind(item_id: String) -> String:
	return String(_field(item_id, "kind", ""))


func item_group(item_id: String) -> String:
	return String(_field(item_id, "group", ""))


func price(item_id: String) -> int:
	return int(_field(item_id, "price", 0))


func max_owned(item_id: String) -> int:
	return int(_field(item_id, "max_owned", 0))


## The item's width as a percent of the tank width (0 for a backdrop).
func width_percent(item_id: String) -> float:
	var value: Variant = _field(item_id, "width", 0)
	return float(value) if value != null else 0.0


func anim(item_id: String) -> String:
	return String(_field(item_id, "anim", "none"))


func is_trophy(item_id: String) -> bool:
	return bool(_field(item_id, "trophy", false))


func trophy_tier(item_id: String) -> int:
	return int(_field(item_id, "tier", 0)) if is_trophy(item_id) else 0


func tier_name(item_id: String) -> String:
	return String(_field(item_id, "tier_name", ""))


func is_backdrop(item_id: String) -> bool:
	return item_kind(item_id) == KIND_BACKDROP


## Purchasable decor: kind floor or water, not a trophy.
func is_decor(item_id: String) -> bool:
	var kind: String = item_kind(item_id)
	return (kind == KIND_FLOOR or kind == KIND_WATER) and not is_trophy(item_id)


## The art path of an item. The catalogue's path wins; when that file is not
## there, the same file name in the `decor/` folder the art Task used.
func art_path(item_id: String) -> String:
	var path: String = String(_field(item_id, "art", ""))
	if path.is_empty():
		return ""
	if ResourceLoader.exists(path):
		return path
	var fallback: String = "%s/decor/%s" % [path.get_base_dir(), path.get_file()]
	if ResourceLoader.exists(fallback):
		return fallback
	return ""


## The item's picture, null when its art file is missing.
func texture(item_id: String) -> Texture2D:
	var path: String = art_path(item_id)
	return load(path) as Texture2D if not path.is_empty() else null


## The ids of a tab's cards in file order. An item whose art file is missing has
## no card (AC-7: adding an entry with art shows a new card).
func cards_in_group(group_id: String) -> Array[String]:
	var ids: Array[String] = []
	for item_id: String in _order:
		if item_group(item_id) == group_id and not art_path(item_id).is_empty():
			ids.append(item_id)
	return ids


## The data check of AC-7: the sum of price × max over every item.
func catalogue_total() -> int:
	var total: int = 0
	for item_id: String in _order:
		total += price(item_id) * max_owned(item_id)
	return total


func _field(item_id: String, key: String, fallback: Variant) -> Variant:
	var entry: Dictionary = _items.get(item_id, {}) as Dictionary
	return entry.get(key, fallback)


# --- Coins and ownership -------------------------------------------------------

func coins() -> int:
	return store.coins


## Owned copies of a decor item (a backdrop or an owned trophy counts 1).
func owned(item_id: String) -> int:
	if is_decor(item_id):
		return store.owned_count(item_id)
	if is_backdrop(item_id):
		return 1 if store.is_backdrop_owned(item_id) else 0
	if is_trophy(item_id):
		return 1 if store.is_trophy_owned(item_id) else 0
	return 0


func placed_count(item_id: String) -> int:
	return store.placed_count_of(item_id)


## Owned copies that are not in the tank.
func in_storage(item_id: String) -> int:
	if not is_decor(item_id) and not is_trophy(item_id):
		return 0
	return maxi(owned(item_id) - placed_count(item_id), 0)


func placed_decor_count() -> int:
	return store.placed_decor_count()


func max_placed() -> int:
	return store.max_placed()


func is_tank_full() -> bool:
	return store.placed_decor_count() >= store.max_placed()


func active_backdrop() -> String:
	return store.aquarium_backdrop


# --- Card states and taps (2.6, 4.3) --------------------------------------------

## What a tap on the card of `item_id` would do now, without doing it.
func card_state(item_id: String) -> CardState:
	if is_backdrop(item_id):
		if store.aquarium_backdrop == item_id:
			return CardState.BACKDROP_ACTIVE
		if store.is_backdrop_owned(item_id):
			return CardState.BACKDROP_OWNED
		return CardState.BUYABLE if store.coins >= price(item_id) else CardState.CANT_AFFORD
	if is_trophy(item_id):
		if not store.is_trophy_owned(item_id):
			return CardState.LOCKED_TROPHY
		return CardState.TROPHY_PLACED if placed_count(item_id) > 0 else CardState.TROPHY_STORAGE
	if not is_decor(item_id):
		return CardState.ALL_OWNED
	# A copy in storage is placed first; only when none is, the tap buys.
	if in_storage(item_id) > 0:
		return CardState.TANK_FULL if is_tank_full() else CardState.IN_STORAGE
	if owned(item_id) >= max_owned(item_id):
		return CardState.ALL_OWNED
	if store.coins < price(item_id):
		return CardState.CANT_AFFORD
	return CardState.TANK_FULL if is_tank_full() else CardState.BUYABLE


## One tap on a card (2.6). Returns {"tap": Tap, "id": String, "index": int,
## "spent": int}: `index` is the placement now holding the item (the new
## selection), -1 when nothing was placed; `spent` the coins taken.
func tap_card(item_id: String) -> Dictionary:
	var result: Dictionary = {"tap": Tap.UNKNOWN, "id": item_id, "index": -1, "spent": 0}
	if not has_item(item_id):
		return result
	match card_state(item_id):
		CardState.BUYABLE:
			var cost: int = price(item_id)
			if is_backdrop(item_id):
				result["tap"] = Tap.BACKDROP_BOUGHT if buy_backdrop(item_id) else Tap.NOTHING
				result["spent"] = cost
				return result
			# The copy is owned first so the store lets it be placed; the coins,
			# the copy and the placement go out in one write.
			var before: int = owned(item_id)
			store.set_owned_count(item_id, before + 1)
			var index: int = _place(item_id)
			if index < 0:
				store.set_owned_count(item_id, before)
				result["tap"] = Tap.NOTHING
				return result
			store.coins = maxi(store.coins - cost, 0)
			store.save()
			result.merge({"tap": Tap.BOUGHT_AND_PLACED, "index": index, "spent": cost}, true)
		CardState.IN_STORAGE, CardState.TROPHY_STORAGE:
			var placed_at: int = _place(item_id)
			if placed_at >= 0:
				store.save()
			result.merge({"tap": (Tap.TROPHY_PLACED if is_trophy(item_id) else Tap.PLACED) if placed_at >= 0 else Tap.NOTHING, "index": placed_at}, true)
		CardState.TROPHY_PLACED:
			var at: int = _last_index_of(item_id)
			if at >= 0:
				store.remove_placement(at)
				store.save()
			result["tap"] = Tap.TROPHY_PUT_AWAY
		CardState.CANT_AFFORD:
			result["tap"] = Tap.TOO_POOR
		CardState.TANK_FULL:
			result["tap"] = Tap.TANK_IS_FULL
		CardState.LOCKED_TROPHY:
			result["tap"] = Tap.LOCKED
		CardState.BACKDROP_OWNED:
			store.set_active_backdrop(item_id)
			store.save()
			result["tap"] = Tap.BACKDROP_SET
		_:
			result["tap"] = Tap.NOTHING
	return result


## A backdrop bought with one tap: the same rules as a decor item, and it is
## made the active one at once (2.6). `tap_card` routes here.
func buy_backdrop(item_id: String) -> bool:
	if not is_backdrop(item_id) or store.is_backdrop_owned(item_id) or store.coins < price(item_id):
		return false
	store.coins = maxi(store.coins - price(item_id), 0)
	store.set_backdrop_owned(item_id, true)
	store.set_active_backdrop(item_id)
	store.save()
	return true


# --- Placing, moving, putting away -----------------------------------------------

## Places a copy that is in storage (free), at the spot with the most room (a
## trophy at its home x when no other trophy covers it).
## Returns the placement index, -1 when nothing could be placed.
func place_from_storage(item_id: String) -> int:
	var index: int = _place(item_id)
	if index >= 0:
		store.save()
	return index


## Moves a placement (a drag ends, a tap-to-slide). The position is clamped
## inside the tank by `clamp_position`; saved at once. False for a bad index.
func move(index: int, x: int, y: int) -> bool:
	var placement: Dictionary = placement_at(index)
	if placement.is_empty():
		return false
	var clamped: Vector2i = clamp_position(String(placement["id"]), x, y)
	if not store.move_placement(index, clamped.x, clamped.y):
		return false
	store.save()
	return true


## The Put away button: the item leaves the tank and stays owned (nothing is
## refunded or spent). False for a bad index.
func put_away(index: int) -> bool:
	if not store.remove_placement(index):
		return false
	store.save()
	return true


## The active backdrop, one at a time; an unowned one is refused.
func set_backdrop(item_id: String) -> bool:
	if not store.set_active_backdrop(item_id):
		return false
	store.save()
	return true


func placements() -> Array[Dictionary]:
	return store.placements()


func placement_count() -> int:
	return store.placement_count()


func placement_at(index: int) -> Dictionary:
	var list: Array[Dictionary] = store.placements()
	if index < 0 or index >= list.size():
		return {}
	return list[index]


## The placement indices in draw order, back to front (2.2): water decor, then
## trophies, then floor decor; inside a layer the order they were placed.
func draw_order() -> Array[int]:
	var indices: Array[int] = []
	for layer: int in [LAYER_WATER, LAYER_TROPHY, LAYER_FLOOR]:
		var list: Array[Dictionary] = store.placements()
		for index: int in range(list.size()):
			if layer_of(String(list[index]["id"])) == layer:
				indices.append(index)
	return indices


func layer_of(item_id: String) -> int:
	if is_trophy(item_id):
		return LAYER_TROPHY
	return LAYER_WATER if item_kind(item_id) == KIND_WATER else LAYER_FLOOR


## The legal spot nearest to (`x`, `y`) for an item (2.6): x keeps the item's
## width inside the tank; a floor item stands on the sand (y is `FLOOR_Y`), a
## trophy on the back row (y is `trophy_y()`, its drawn width kept inside); a
## water item stays inside the water.
func clamp_position(item_id: String, x: int, y: int) -> Vector2i:
	if is_trophy(item_id):
		var half_trophy: int = trophy_half_width(item_id)
		return Vector2i(clampi(x, half_trophy, ProgressStore.POSITION_MAX - half_trophy), trophy_y())
	var half_x: int = roundi(width_percent(item_id) * 5.0)
	var clamped_x: int = clampi(x, half_x, ProgressStore.POSITION_MAX - half_x)
	if item_kind(item_id) != KIND_WATER:
		return Vector2i(clamped_x, FLOOR_Y)
	var half_y: int = roundi(width_percent(item_id) * WATER_HALF_HEIGHT_PER_WIDTH)
	return Vector2i(clamped_x, clampi(y, half_y, SAND_TOP - half_y))


## The x (thousandths) with the most room for an item; leftmost on a tie.
## Deterministic. A floor item counts the floor items placed, a water item every
## placed item (as before), a trophy only the other trophies (`trophy_free_x`):
## trophies and floor decor do not count against each other (SOU-267).
func free_x(item_id: String) -> int:
	if is_trophy(item_id):
		return trophy_free_x(item_id, _trophy_spots(-1))
	var water: bool = item_kind(item_id) == KIND_WATER
	var half: int = roundi(width_percent(item_id) * 5.0)
	var taken: Array[int] = []
	for placement: Dictionary in store.placements():
		var other_id: String = String(placement["id"])
		if is_trophy(other_id) and not water:
			continue
		if item_kind(other_id) != KIND_WATER or water:
			taken.append(int(placement["x"]))
	var best_x: int = clampi(500, half, ProgressStore.POSITION_MAX - half)
	var best_gap: int = -1
	var x: int = half
	while x <= ProgressStore.POSITION_MAX - half:
		var gap: int = ProgressStore.POSITION_MAX
		for other: int in taken:
			gap = mini(gap, absi(other - x))
		if gap > best_gap:
			best_gap = gap
			best_x = x
		x += FREE_X_STEP
	return best_x


func _place(item_id: String) -> int:
	if not store.can_place(item_id):
		return -1
	var x: int = trophy_place_x(item_id, _trophy_spots(-1)) if is_trophy(item_id) else free_x(item_id)
	var spot: Vector2i = clamp_position(item_id, x, WATER_DEFAULT_Y)
	return store.add_placement(item_id, spot.x, spot.y)


func _last_index_of(item_id: String) -> int:
	var list: Array[Dictionary] = store.placements()
	for index: int in range(list.size() - 1, -1, -1):
		if list[index]["id"] == item_id:
			return index
	return -1


# --- Trophies (2.5) -------------------------------------------------------------

## The trophy ids in tier order.
func trophy_ids() -> Array[String]:
	return store.trophy_ids()


## Owned if and only if the tier's bit of `tiers_paid` is set.
func is_trophy_owned(item_id: String) -> bool:
	return store.is_trophy_owned(item_id)


## True while an earned trophy has never been auto-placed: the gold dot on the
## menu's Aquarium button (3.2).
func has_unseen_trophy() -> bool:
	for item_id: String in store.trophy_ids():
		if store.is_trophy_owned(item_id) and not store.is_trophy_seen(store.trophy_tier(item_id)):
			return true
	return false


## The first open after a trophy was earned (2.5): every earned trophy that was
## never placed goes on the back row at its home x (`trophy_place_x`) and its
## `trophy_seen` bit is set.
## It never counts toward the limit and plays no cue (the audio spec 3.1).
## Saves when anything changed; returns the trophy ids it placed.
func place_new_trophies() -> Array[String]:
	var placed: Array[String] = []
	var changed: bool = false
	for item_id: String in store.trophy_ids():
		var tier: int = store.trophy_tier(item_id)
		if not store.is_trophy_owned(item_id) or store.is_trophy_seen(tier):
			continue
		store.set_trophy_seen(tier)
		changed = true
		if store.placed_count_of(item_id) == 0 and _place(item_id) >= 0:
			placed.append(item_id)
	if changed:
		store.save()
	return placed


# --- The trophy back row (2.5, SOU-267) ------------------------------------------

## A trophy's size in the tank as a share of the decor scale (`aquarium_trophy_scale`;
## 1 when the balance file has none). The card pictures do not use it.
func trophy_scale() -> float:
	return balance.get_float("aquarium_trophy_scale") if balance.has("aquarium_trophy_scale") else 1.0


## The scale an item is drawn at in the tank, on top of the decor scale: the trophy
## scale for a trophy, 1 for decor.
func draw_scale(item_id: String) -> float:
	return trophy_scale() if is_trophy(item_id) else 1.0


## The back row's y in thousandths of the tank height (`aquarium_trophy_y`; the
## floor line when the balance file has none).
func trophy_y() -> int:
	return balance.get_int("aquarium_trophy_y") if balance.has("aquarium_trophy_y") else FLOOR_Y


## A trophy's home x on the back row (`home_x` of the catalogue), -1 when it has none.
func home_x(item_id: String) -> int:
	return int(_field(item_id, "home_x", -1)) if is_trophy(item_id) else -1


## Half the drawn width of a trophy, in thousandths of the tank width: its picture's
## opaque area (the widest side from the canvas centre) at the decor scale times the
## trophy scale; half the catalogue width times the trophy scale when it has no art.
## It does not depend on the tank's size: x and the picture both scale with its width.
func trophy_half_width(item_id: String) -> int:
	var half: float = width_percent(item_id) * 5.0
	var texture_now: Texture2D = texture(item_id)
	if texture_now != null:
		var used: Rect2i = DecorArt.used_rect(texture_now)
		var extent: float = maxf(CANVAS_CENTRE_X - float(used.position.x), float(used.end.x) - CANVAS_CENTRE_X)
		half = extent * UiTokens.AQUA_DECOR_SCALE / DecorArt.CANVAS * float(ProgressStore.POSITION_MAX)
	return ceili(half * trophy_scale())


## The x a trophy is placed at among the trophies of `spots` ({x, half width} each):
## its home x, or the freest x of the back row when another trophy covers it.
func trophy_place_x(item_id: String, spots: Array[Vector2i]) -> int:
	var half: int = trophy_half_width(item_id)
	var home: int = home_x(item_id)
	if home >= 0:
		home = clampi(home, half, ProgressStore.POSITION_MAX - half)
		if _trophy_room(home, half, spots) >= 0:
			return home
	return trophy_free_x(item_id, spots)


## The x of the back row where a trophy has the most room between the pictures of
## the trophies of `spots` (floor decor does not count); leftmost on a tie.
func trophy_free_x(item_id: String, spots: Array[Vector2i]) -> int:
	var half: int = trophy_half_width(item_id)
	var best_x: int = half
	var best_room: int = -ProgressStore.POSITION_MAX - 1
	var x: int = half
	while x <= ProgressStore.POSITION_MAX - half:
		var room: int = _trophy_room(x, half, spots)
		if room > best_room:
			best_room = room
			best_x = x
		x += FREE_X_STEP
	return best_x


## The smallest gap between a trophy picture at `x` and those of `spots` (negative:
## they overlap); the tank width when there is none.
func _trophy_room(x: int, half: int, spots: Array[Vector2i]) -> int:
	var room: int = ProgressStore.POSITION_MAX
	for spot: Vector2i in spots:
		room = mini(room, absi(spot.x - x) - half - spot.y)
	return room


## The placed trophies as {x, half width}, without placement `skip`.
func _trophy_spots(skip: int) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	var list: Array[Dictionary] = store.placements()
	for index: int in range(list.size()):
		var item_id: String = String(list[index]["id"])
		if index != skip and is_trophy(item_id):
			spots.append(Vector2i(int(list[index]["x"]), trophy_half_width(item_id)))
	return spots


## Old saves (2.5, SOU-267): a trophy placed before the back row (its y is not the
## row's) is put on the row now: y from the rule, x clamped. Each such trophy whose
## picture then overlaps another trophy's moves to its home x (or the freest x of
## the row when a trophy that stays covers it), in tier order. Trophies already on
## the row are never moved, so this runs once: afterwards every trophy is on the
## row, and a drag keeps it there. A trophy that was put away stays put away; no
## placement is added or removed. Saves when anything changed; true then.
func settle_trophy_row() -> bool:
	var row_y: int = trophy_y()
	var list: Array[Dictionary] = store.placements()
	var old: Array[int] = []
	for index: int in range(list.size()):
		if is_trophy(String(list[index]["id"])) and int(list[index]["y"]) != row_y:
			old.append(index)
	if old.is_empty():
		return false
	for index: int in old:
		var spot: Vector2i = clamp_position(String(list[index]["id"]), int(list[index]["x"]), row_y)
		store.move_placement(index, spot.x, spot.y)
	var moving: Array[int] = []
	for index: int in old:
		var item_id: String = String(list[index]["id"])
		var x: int = int(store.placements()[index]["x"])
		if _trophy_room(x, trophy_half_width(item_id), _trophy_spots(index)) < 0:
			moving.append(index)
	moving.sort_custom(func(a: int, b: int) -> bool:
		return trophy_tier(String(list[a]["id"])) < trophy_tier(String(list[b]["id"])))
	var staying: Array[Vector2i] = []
	for index: int in range(list.size()):
		var item_id: String = String(list[index]["id"])
		if is_trophy(item_id) and not moving.has(index):
			staying.append(Vector2i(int(store.placements()[index]["x"]), trophy_half_width(item_id)))
	for index: int in moving:
		var item_id: String = String(list[index]["id"])
		var x: int = trophy_place_x(item_id, staying)
		store.move_placement(index, x, row_y)
		staying.append(Vector2i(x, trophy_half_width(item_id)))
	store.save()
	return true


# --- Residents (2.3) --------------------------------------------------------------

## The sizes of the Ocean Book entries that are unlocked, largest first (larger
## sizes are drawn behind smaller ones). At most 11.
func residents() -> Array[int]:
	var sizes: Array[int] = []
	for size: int in range(store.size_count(), 0, -1):
		if store.is_unlocked(size):
			sizes.append(size)
	return sizes


## The fixed swim of one size (phase2-design.md 3.2), read from the balance file
## (index = size - 1): {"lane", "speed", "direction", "start_x", "scale", "row"}.
## `lane` is the body centre as a share (0 to 1) of the water height from its top;
## `speed` percent of the tank width per second; `direction` +1 right or -1 left;
## `start_x` the body centre in percent of the tank width; `scale` the resident's
## share of its pool radius; `row` the sizes that share this lane, direction and
## speed, smallest first. A function of the size and the balance only: two runs
## show the same picture. The row's turn points need the bodies' widths, which only
## the drawn art knows: `row_turn_low` takes them.
func resident_layout(size: int) -> Dictionary:
	return {
		"lane": _resident_value("aquarium_lanes", size),
		"speed": _resident_value("aquarium_swim_speeds", size),
		"direction": 1 if _resident_value("aquarium_directions", size) >= 0.0 else -1,
		"start_x": _resident_value("aquarium_start_x", size),
		"scale": _resident_value("aquarium_resident_scales", size),
		"row": resident_row(size),
	}


## The sizes of one row (3.2): every size whose lane, direction and speed equal
## those of `size`, smallest first. The rows come from the table, never typed in.
func resident_row(size: int) -> Array[int]:
	var row: Array[int] = []
	var lane: float = _resident_value("aquarium_lanes", size)
	var speed: float = _resident_value("aquarium_swim_speeds", size)
	var direction: float = signf(_resident_value("aquarium_directions", size))
	for other: int in range(1, store.size_count() + 1):
		if is_equal_approx(_resident_value("aquarium_lanes", other), lane) \
				and is_equal_approx(_resident_value("aquarium_swim_speeds", other), speed) \
				and is_equal_approx(signf(_resident_value("aquarium_directions", other)), direction):
			row.append(other)
	return row


## The low turn point of the row of `size` in percent of the tank width (3.2):
## half the widest body of the row plus `aquarium_wall_margin`. `body_widths` maps a
## size to its body width in percent of the tank width; a size missing from it
## counts 0. The high turn point is 100 minus this.
func row_turn_low(size: int, body_widths: Dictionary) -> float:
	var widest: float = 0.0
	for other: int in resident_row(size):
		widest = maxf(widest, float(body_widths.get(other, 0.0)))
	return minf(widest * 0.5 + balance.get_float("aquarium_wall_margin"), 50.0)


func _resident_value(key: String, size: int) -> float:
	var values: PackedFloat64Array = balance.get_float_array(key)
	if values.is_empty():
		return 0.0
	return values[clampi(size - 1, 0, values.size() - 1)]


## Where a resident is `seconds` after the screen opened: {"x" (percent of the
## tank width, the body centre), "direction" (+1 or -1, the way it is going),
## "turn" (seconds since it last reached a turn point, or a large number before
## the first: the eyes ease over `TURN_S`), "bob" (water height share, +/-)}.
## `low` is the row's low turn point in percent (`row_turn_low`); the high one is
## 100 - low, so every creature of a row turns at the same two points.
## `still` (Reduce Motion): it stands at its start x with no bob.
func resident_state(size: int, seconds: float, low: float, still: bool = false) -> Dictionary:
	var high: float = 100.0 - low
	var span: float = maxf(high - low, 0.001)
	var start: float = clampf(_resident_value("aquarium_start_x", size), low, high)
	var direction: int = 1 if _resident_value("aquarium_directions", size) >= 0.0 else -1
	if still:
		return {"x": start, "direction": direction, "turn": 1000.0, "bob": 0.0}
	var speed: float = _resident_value("aquarium_swim_speeds", size)
	# Unfold the swim on a line, then fold it back at the walls.
	var travelled: float = speed * maxf(seconds, 0.0)
	var unfolded: float = (start - low if direction > 0 else high - start) + travelled
	var period: float = 2.0 * span
	var phase: float = fmod(unfolded, period)
	var heading: int = direction
	if phase > span:
		phase = period - phase
		heading = -direction
	var x_now: float = low + phase if direction > 0 else high - phase
	# Seconds since the last wall: distance travelled since the last multiple
	# of the span, divided by the speed.
	var since_wall: float = 1000.0
	if speed > 0.0:
		var first: float = (span - (start - low)) if direction > 0 else (span - (high - start))
		if travelled >= first:
			since_wall = fmod(travelled - first, span) / speed
	var amplitude: float = balance.get_float("aquarium_bob_amplitude") / 100.0
	var period_s: float = maxf(balance.get_float("aquarium_bob_period_s"), 0.001)
	return {
		"x": x_now,
		"direction": heading,
		"turn": since_wall,
		"bob": sin(TAU * (seconds / period_s + float(size) / 11.0)) * amplitude,
	}
