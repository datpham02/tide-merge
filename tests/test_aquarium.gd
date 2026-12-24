extends TestCase
## M4-A2 (SOU-179, m4-design.md sections 2.2 to 2.6 and AC-5 to AC-22): the rules
## of My Aquarium without a scene: the catalogue and its data check, the one-tap
## buy that places and selects, placing from storage, the placed limit, moving,
## putting away, the backdrops, the trophy rule, the resident layout and the
## save. Every test uses its own progress file in `user://`.

## SOU-185: catalogue items whose art is a later Task (m5 7.3 and 12.1: trophies 7
## and 8, art by `game-artist`). Remove an id once its PNG is in `assets/aquarium/`.
const ART_PENDING: Array[String] = ["trophy_7", "trophy_8"]

var PROGRESS_PATH: String = unique_user_path("test_aquarium_progress.cfg")
var CATALOGUE_COPY: String = unique_user_path("test_aquarium_catalogue.json")


func _remove(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _new(coins: int = 0, catalogue: String = ProgressStore.CATALOGUE_PATH) -> Aquarium:
	_remove(PROGRESS_PATH)
	var balance: Balance = Balance.load_default()
	var economy: Economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH, catalogue), balance)
	economy.store.coins = coins
	return Aquarium.new(economy, catalogue)


## Reads the saved file back into a second store (what the next launch sees).
func _reload(aquarium: Aquarium) -> ProgressStore:
	return ProgressStore.load_from(aquarium.balance, PROGRESS_PATH)


func _finish() -> bool:
	_remove(PROGRESS_PATH)
	_remove(CATALOGUE_COPY)
	return true


# --- AC-7: the catalogue -----------------------------------------------------------

func test_the_catalogue_holds_fifteen_decor_items_three_paid_backdrops_and_costs_2800() -> bool:
	var aquarium: Aquarium = _new()
	var decor: int = 0
	var paid_backdrops: int = 0
	var decor_total: int = 0
	var backdrop_total: int = 0
	for item_id: String in aquarium.item_ids():
		if aquarium.is_decor(item_id):
			decor += 1
			decor_total += aquarium.price(item_id) * aquarium.max_owned(item_id)
		elif aquarium.is_backdrop(item_id) and aquarium.price(item_id) > 0:
			paid_backdrops += 1
			backdrop_total += aquarium.price(item_id) * aquarium.max_owned(item_id)
	assert_eq(decor, 15, "15 decor items")
	assert_eq(paid_backdrops, 3, "3 paid backdrops")
	assert_eq(decor_total, 2250, "decor 2,250")
	assert_eq(backdrop_total, 550, "backdrops 550")
	assert_eq(aquarium.catalogue_total(), 2800, "the whole catalogue costs 2,800 coins")
	# SOU-185 (m5 7.3): was `assert_eq(aquarium.trophy_ids().size(), 6, "six trophies")`.
	assert_eq(aquarium.trophy_ids().size(), 8, "eight trophies")
	assert_eq(aquarium.groups().size(), 6, "six tabs")
	# SOU-185: every item had its art. The M5 trophies' art is a later Task (m5 12.1,
	# ART_PENDING); until it lands such an item has no card (AC-7), never a broken one.
	for item_id: String in aquarium.item_ids():
		if ART_PENDING.has(item_id) and aquarium.art_path(item_id).is_empty():
			assert_true(not aquarium.cards_in_group(aquarium.item_group(item_id)).has(item_id), "%s has no card until its art lands" % item_id)
			continue
		assert_true(not aquarium.art_path(item_id).is_empty(), "%s has its art file" % item_id)
		assert_true(aquarium.texture(item_id) != null, "%s loads" % item_id)
	return _finish()


func test_a_price_in_the_file_changes_the_card_and_the_charge_and_an_entry_adds_a_card() -> bool:
	var data: Dictionary = Aquarium.load_catalogue()
	for entry: Variant in data["items"]:
		if (entry as Dictionary)["id"] == "seagrass":
			(entry as Dictionary)["price"] = 77
	(data["items"] as Array).append({"id": "test_urchin", "name": "Urchin", "kind": "floor", "group": "fun", "price": 10,
		"max_owned": 2, "width": 9, "anim": "none", "art": "res://assets/aquarium/decor/pebbles.png"})
	var file: FileAccess = FileAccess.open(CATALOGUE_COPY, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var aquarium: Aquarium = _new(100, CATALOGUE_COPY)
	assert_eq(aquarium.price("seagrass"), 77, "the price comes from the file")
	assert_true(aquarium.cards_in_group("fun").has("test_urchin"), "a new entry with art shows a new card")
	var result: Dictionary = aquarium.tap_card("seagrass")
	assert_eq(result["tap"], Aquarium.Tap.BOUGHT_AND_PLACED, "bought")
	assert_eq(aquarium.coins(), 23, "the charge is the file's price")
	return _finish()


# --- AC-8 to AC-11: buying, storage, the limit ----------------------------------------

func test_one_tap_buys_places_selects_and_saves_before_the_next_frame() -> bool:
	var aquarium: Aquarium = _new(100)
	assert_eq(aquarium.card_state("seagrass"), Aquarium.CardState.BUYABLE, "buyable")
	var result: Dictionary = aquarium.tap_card("seagrass")
	assert_eq(result["tap"], Aquarium.Tap.BOUGHT_AND_PLACED, "bought and placed in one step")
	assert_eq(result["spent"], 30, "30 coins")
	assert_eq(aquarium.coins(), 70, "balance 70")
	assert_eq(aquarium.owned("seagrass"), 1, "owned 1 of 3")
	assert_eq(aquarium.placed_count("seagrass"), 1, "in the tank")
	assert_eq(aquarium.placement_at(int(result["index"]))["id"], "seagrass", "the index is the new copy (the selection)")
	var saved: ProgressStore = _reload(aquarium)
	assert_eq(saved.coins, 70, "the file shows the new balance")
	assert_eq(saved.owned_count("seagrass"), 1, "and own_seagrass=1")
	assert_eq(saved.placed_count_of("seagrass"), 1, "and the placement")
	return _finish()


func test_a_card_that_cannot_be_afforded_or_is_complete_changes_nothing() -> bool:
	var aquarium: Aquarium = _new(29)
	assert_eq(aquarium.card_state("seagrass"), Aquarium.CardState.CANT_AFFORD, "greyed with 29 coins")
	var result: Dictionary = aquarium.tap_card("seagrass")
	assert_eq(result["tap"], Aquarium.Tap.TOO_POOR, "a tap is refused")
	assert_eq(aquarium.coins(), 29, "no coin spent")
	assert_eq(aquarium.placement_count(), 0, "nothing placed")
	aquarium.store.coins = 1000
	for _copy: int in range(3):
		aquarium.tap_card("seagrass")
	assert_eq(aquarium.owned("seagrass"), 3, "three of three")
	assert_eq(aquarium.card_state("seagrass"), Aquarium.CardState.ALL_OWNED, "a check")
	var before: int = aquarium.coins()
	assert_eq(aquarium.tap_card("seagrass")["tap"], Aquarium.Tap.NOTHING, "a tap does nothing")
	assert_eq(aquarium.coins(), before, "and costs nothing")
	return _finish()


func test_a_copy_in_storage_is_placed_free_and_only_then_the_next_tap_buys() -> bool:
	var aquarium: Aquarium = _new(500)
	var bought: Dictionary = aquarium.tap_card("seagrass")
	aquarium.put_away(int(bought["index"]))
	assert_eq(aquarium.in_storage("seagrass"), 1, "one copy in storage")
	assert_eq(aquarium.card_state("seagrass"), Aquarium.CardState.IN_STORAGE, "the place badge")
	var coins_before: int = aquarium.coins()
	var placed: Dictionary = aquarium.tap_card("seagrass")
	assert_eq(placed["tap"], Aquarium.Tap.PLACED, "placed")
	assert_eq(aquarium.coins(), coins_before, "free: the balance is unchanged")
	assert_eq(aquarium.owned("seagrass"), 1, "still one copy")
	assert_eq(aquarium.tap_card("seagrass")["tap"], Aquarium.Tap.BOUGHT_AND_PLACED, "all placed: the next tap buys")
	assert_eq(aquarium.owned("seagrass"), 2, "two copies")
	return _finish()


func test_sixteen_placed_make_the_tank_full_but_not_for_backdrops_and_trophies() -> bool:
	var aquarium: Aquarium = _new(99999)
	# SOU-185 (m5 7.2): was `tiers_paid = 63` (six tiers); every trophy is now 255.
	aquarium.store.tiers_paid = 255
	var fills: int = 0
	for item_id: String in ["pebbles", "seagrass", "starfish", "kelp", "spiral_shell", "bubble_stream"]:
		for _copy: int in range(3):
			if fills < 16 and int(aquarium.tap_card(item_id)["tap"]) == Aquarium.Tap.BOUGHT_AND_PLACED:
				fills += 1
	assert_eq(aquarium.placed_decor_count(), 16, "16 purchased items placed")
	for trophy: String in aquarium.trophy_ids():
		# SOU-185: a trophy with no art yet has no card to tap (ART_PENDING).
		if ART_PENDING.has(trophy) and aquarium.art_path(trophy).is_empty():
			continue
		assert_eq(aquarium.tap_card(trophy)["tap"], Aquarium.Tap.TROPHY_PLACED, "%s is placed past the limit" % trophy)
	assert_eq(aquarium.placed_decor_count(), 16, "trophies are not counted")
	var coins_before: int = aquarium.coins()
	var count_before: int = aquarium.placement_count()
	assert_eq(aquarium.card_state("fan_coral"), Aquarium.CardState.TANK_FULL, "a buyable floor card: tank full")
	assert_eq(aquarium.tap_card("fan_coral")["tap"], Aquarium.Tap.TANK_IS_FULL, "the tap says so")
	assert_eq(aquarium.coins(), coins_before, "nothing spent")
	assert_eq(aquarium.placement_count(), count_before, "nothing placed")
	assert_eq(aquarium.tap_card("sunset_reef")["tap"], Aquarium.Tap.BACKDROP_BOUGHT, "a backdrop can still be bought")
	# A copy in storage cannot be placed either.
	aquarium.put_away(0)
	aquarium.tap_card("fan_coral")
	assert_eq(aquarium.placed_decor_count(), 16, "back to 16")
	assert_eq(aquarium.card_state("pebbles"), Aquarium.CardState.TANK_FULL, "a storage card: tank full")
	return _finish()


# --- AC-12, AC-13, AC-15: moving, putting away, layers --------------------------------

func test_floor_items_stand_on_the_sand_and_stay_inside_and_water_items_stay_in_the_water() -> bool:
	var aquarium: Aquarium = _new(1000)
	var floor_index: int = int(aquarium.tap_card("mossy_rock")["index"])
	var water_index: int = int(aquarium.tap_card("glow_jelly")["index"])
	assert_true(aquarium.move(floor_index, -50, 100), "a drag ends")
	var rock: Dictionary = aquarium.placement_at(floor_index)
	assert_eq(int(rock["y"]), Aquarium.FLOOR_Y, "a floor item keeps y on the sand")
	assert_eq(int(rock["x"]), 100, "clamped so a 20 % wide item stays inside (half = 100)")
	aquarium.move(floor_index, 5000, 0)
	assert_eq(int(aquarium.placement_at(floor_index)["x"]), 900, "and on the right")
	aquarium.move(water_index, 500, 5000)
	var jelly: Dictionary = aquarium.placement_at(water_index)
	assert_true(int(jelly["y"]) <= Aquarium.SAND_TOP, "a water item stays above the sand")
	aquarium.move(water_index, 500, -300)
	assert_true(int(aquarium.placement_at(water_index)["y"]) > 0, "and below the top")
	aquarium.move(water_index, 321, 400)
	var saved: ProgressStore = _reload(aquarium)
	var saved_jelly: Dictionary = {}
	for placement: Dictionary in saved.placements():
		if placement["id"] == "glow_jelly":
			saved_jelly = placement
	assert_eq(int(saved_jelly["x"]), 321, "the place is saved at the drop")
	assert_eq(int(saved_jelly["y"]), 400, "x and y")
	assert_true(not aquarium.move(99, 0, 0), "a bad index is refused")
	return _finish()


func test_put_away_keeps_the_item_owned_refunds_nothing_and_it_can_be_placed_again() -> bool:
	var aquarium: Aquarium = _new(200)
	var index: int = int(aquarium.tap_card("fan_coral")["index"])
	var after_buy: int = aquarium.coins()
	assert_true(aquarium.put_away(index), "put away")
	assert_eq(aquarium.coins(), after_buy, "no refund, nothing spent")
	assert_eq(aquarium.owned("fan_coral"), 1, "still owned")
	assert_eq(aquarium.placed_count("fan_coral"), 0, "not in the tank")
	assert_eq(aquarium.card_state("fan_coral"), Aquarium.CardState.IN_STORAGE, "in storage")
	assert_eq(aquarium.tap_card("fan_coral")["tap"], Aquarium.Tap.PLACED, "placed again")
	assert_eq(aquarium.coins(), after_buy, "free")
	assert_true(not aquarium.put_away(7), "a bad index is refused")
	return _finish()


## SOU-267 (Board 2026-12-24, m4-design.md 2.2): was "water, floor in placing order,
## trophy last" (test_layers_draw_water_then_floor_then_trophies_...). The trophies
## now stand on the back row, behind the player's floor decor.
func test_layers_draw_water_then_trophies_then_floor_and_overlap_is_allowed() -> bool:
	var aquarium: Aquarium = _new(2000)
	aquarium.store.tiers_paid = 1
	var trophy: Dictionary = aquarium.tap_card("trophy_1")
	var floor_a: Dictionary = aquarium.tap_card("fan_coral")
	var water: Dictionary = aquarium.tap_card("bubble_stream")
	var floor_b: Dictionary = aquarium.tap_card("brain_coral")
	var order: Array[int] = aquarium.draw_order()
	assert_eq(order, [int(water["index"]), int(trophy["index"]), int(floor_a["index"]), int(floor_b["index"])], "water, trophy, then floor in placing order")
	aquarium.move(int(floor_a["index"]), 500, 0)
	aquarium.move(int(floor_b["index"]), 500, 0)
	assert_eq(aquarium.placement_count(), 4, "two items on the same spot are both kept")
	return _finish()


# --- AC-14: backdrops -----------------------------------------------------------------

func test_backdrops_one_active_the_free_one_owned_and_a_tap_buys_the_rest() -> bool:
	var aquarium: Aquarium = _new(500)
	assert_eq(aquarium.active_backdrop(), "blue_lagoon", "Blue Lagoon is active")
	assert_eq(aquarium.card_state("blue_lagoon"), Aquarium.CardState.BACKDROP_ACTIVE, "with the gold ring")
	assert_eq(aquarium.owned("blue_lagoon"), 1, "free and owned from the start")
	assert_eq(aquarium.tap_card("sunset_reef")["tap"], Aquarium.Tap.BACKDROP_BOUGHT, "bought")
	assert_eq(aquarium.coins(), 350, "for 150")
	assert_eq(aquarium.active_backdrop(), "sunset_reef", "and made active")
	assert_eq(aquarium.tap_card("blue_lagoon")["tap"], Aquarium.Tap.BACKDROP_SET, "an owned one becomes active at once")
	assert_eq(aquarium.active_backdrop(), "blue_lagoon", "exactly one")
	assert_eq(aquarium.tap_card("kelp_forest")["tap"], Aquarium.Tap.BACKDROP_BOUGHT, "kelp forest")
	assert_eq(aquarium.coins(), 100, "for 250")
	assert_eq(aquarium.tap_card("deep_blue")["tap"], Aquarium.Tap.TOO_POOR, "100 coins do not buy a 150 backdrop")
	assert_eq(_reload(aquarium).aquarium_backdrop, "kelp_forest", "the backdrop survives a restart")
	return _finish()


# --- AC-16 to AC-18: trophies ---------------------------------------------------------

func test_a_trophy_is_owned_if_and_only_if_its_tier_bit_is_set() -> bool:
	var aquarium: Aquarium = _new()
	for tier: int in range(1, 7):
		var trophy: String = "trophy_%d" % tier
		assert_true(not aquarium.is_trophy_owned(trophy), "%s is locked on a new install" % trophy)
		assert_eq(aquarium.card_state(trophy), Aquarium.CardState.LOCKED_TROPHY, "a locked card")
		assert_eq(aquarium.trophy_tier(trophy), tier, "its tier")
	aquarium.store.tiers_paid = 0b000101
	assert_true(aquarium.is_trophy_owned("trophy_1") and aquarium.is_trophy_owned("trophy_3"), "bits 0 and 2 own trophies 1 and 3")
	assert_true(not aquarium.is_trophy_owned("trophy_2"), "and not 2")
	assert_eq(aquarium.tap_card("trophy_2")["tap"], Aquarium.Tap.LOCKED, "a locked card shakes: no effect")
	assert_eq(aquarium.placement_count(), 0, "nothing placed")
	assert_eq(Aquarium.trophy_for_tier(4)["id"], "trophy_4", "the win overlay finds a tier's trophy")
	assert_true(Aquarium.trophy_for_tier(9).is_empty(), "and nothing for an unknown tier")
	return _finish()


func test_the_first_open_places_an_earned_trophy_once_and_it_can_be_put_away_and_placed_free() -> bool:
	var aquarium: Aquarium = _new(500)
	aquarium.store.tiers_paid = 0b000011
	assert_true(aquarium.has_unseen_trophy(), "the menu dot is lit")
	var placed: Array[String] = aquarium.place_new_trophies()
	assert_eq(placed, ["trophy_1", "trophy_2"], "both earned trophies are placed on the sand")
	assert_true(not aquarium.has_unseen_trophy(), "the dot clears after that open")
	assert_eq(aquarium.store.trophy_seen, 3, "trophy_seen is set")
	assert_eq(aquarium.placed_decor_count(), 0, "a trophy never counts toward the 16")
	var xs: Array[int] = []
	for placement: Dictionary in aquarium.placements():
		# SOU-267: was `Aquarium.FLOOR_Y` ("on the sand"); trophies stand on the back row.
		assert_eq(int(placement["y"]), aquarium.trophy_y(), "on the back row")
		xs.append(int(placement["x"]))
	assert_true(absi(xs[0] - xs[1]) >= 200, "at a free x, not on top of the other (%s)" % [xs])
	# SOU-267: each at its home x.
	assert_eq(xs, [70, 930], "at their home places")
	assert_true(aquarium.place_new_trophies().is_empty(), "the second open places nothing")
	# Put away, then place again free.
	assert_eq(aquarium.tap_card("trophy_1")["tap"], Aquarium.Tap.TROPHY_PUT_AWAY, "a tap on a placed trophy takes it")
	assert_eq(aquarium.placement_count(), 1, "one left")
	assert_true(aquarium.place_new_trophies().is_empty(), "it is not auto-placed again")
	assert_eq(aquarium.tap_card("trophy_1")["tap"], Aquarium.Tap.TROPHY_PLACED, "placed again")
	assert_eq(aquarium.coins(), 500, "free")
	var saved: ProgressStore = _reload(aquarium)
	assert_eq(saved.trophy_seen, 3, "trophy_seen survives a restart")
	assert_eq(saved.placement_count(), 2, "and the placements")
	return _finish()


func test_a_save_from_before_m4_with_cleared_tiers_shows_those_trophies_on_the_first_open() -> bool:
	_remove(PROGRESS_PATH)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", 2)
	file.set_value("coins", "balance", 12)
	file.set_value("climb", "tiers_paid", 7)
	file.save(PROGRESS_PATH)
	var balance: Balance = Balance.load_default()
	var economy: Economy = Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance)
	var aquarium: Aquarium = Aquarium.new(economy)
	assert_eq(economy.coins(), 12, "everything kept")
	assert_eq(aquarium.active_backdrop(), "blue_lagoon", "the default backdrop")
	assert_eq(aquarium.placement_count(), 0, "an empty tank")
	assert_eq(aquarium.place_new_trophies().size(), 3, "three trophies on the first open")
	var saved: ProgressStore = _reload(aquarium)
	assert_eq(saved.placement_count(), 3, "saved")
	var config: ConfigFile = ConfigFile.new()
	config.load(PROGRESS_PATH)
	# SOU-203 (m6 8.1): was version 3.
	assert_eq(int(config.get_value("meta", "version", 0)), 5, "the next write saves version 5")
	return _finish()


func test_a_trophy_that_is_no_longer_owned_is_dropped_silently_on_load() -> bool:
	var aquarium: Aquarium = _new()
	aquarium.store.tiers_paid = 1
	aquarium.place_new_trophies()
	aquarium.store.tiers_paid = 0
	aquarium.store.save()
	var saved: ProgressStore = _reload(aquarium)
	assert_eq(saved.placement_count(), 0, "the placement of a trophy that is not owned is dropped")
	return _finish()


# --- SOU-267: the trophy back row (Board 2026-12-24) -------------------------------------

const HOMES: Dictionary = {"trophy_1": 70, "trophy_2": 930, "trophy_3": 178, "trophy_4": 822,
	"trophy_5": 296, "trophy_6": 706, "trophy_7": 420, "trophy_8": 566}


## The free x of the build before SOU-267: the x farthest from every floor item and
## trophy placed, half the catalogue width kept inside, leftmost on a tie. Used to
## write the trophy positions an old save holds.
func _old_free_x(aquarium: Aquarium, item_id: String, taken: Array[int]) -> int:
	var half: int = roundi(aquarium.width_percent(item_id) * 5.0)
	var best_x: int = clampi(500, half, 1000 - half)
	var best_gap: int = -1
	var x: int = half
	while x <= 1000 - half:
		var gap: int = 1000
		for other: int in taken:
			gap = mini(gap, absi(other - x))
		if gap > best_gap:
			best_gap = gap
			best_x = x
		x += Aquarium.FREE_X_STEP
	return best_x


## Writes an old save: every tier cleared and seen, the trophies of `trophy_ids`
## placed (in that order) where the old build put them, at the old y 950, after the
## floor items of `floor_ids` at the old free x.
func _write_old_save(trophy_ids: Array[String], floor_ids: Array[String] = []) -> Array[Dictionary]:
	var probe: Aquarium = _new()
	_remove(PROGRESS_PATH)
	var placed: Array[Dictionary] = []
	var taken: Array[int] = []
	for item_id: String in floor_ids + trophy_ids:
		var x: int = _old_free_x(probe, item_id, taken)
		taken.append(x)
		placed.append({"id": item_id, "x": x, "y": 950})
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", 5)
	file.set_value("climb", "tiers_paid", 255)
	file.set_value("aquarium", "trophy_seen", 255)
	for item_id: String in floor_ids:
		file.set_value("aquarium", "own_" + item_id, 1)
	file.set_value("aquarium", "placed_count", placed.size())
	for index: int in range(placed.size()):
		file.set_value("aquarium", "p_%d" % (index + 1), "%s,%d,%d" % [placed[index]["id"], placed[index]["x"], placed[index]["y"]])
	file.save(PROGRESS_PATH)
	return placed


func _load_saved() -> Aquarium:
	var balance: Balance = Balance.load_default()
	return Aquarium.new(Economy.new(ProgressStore.load_from(balance, PROGRESS_PATH), balance))


## True when no two trophy pictures of `aquarium` overlap on the back row.
func _assert_no_trophy_overlap(aquarium: Aquarium, label: String) -> void:
	var list: Array[Dictionary] = aquarium.placements()
	for a: int in range(list.size()):
		for b: int in range(a + 1, list.size()):
			var id_a: String = String(list[a]["id"])
			var id_b: String = String(list[b]["id"])
			if not aquarium.is_trophy(id_a) or not aquarium.is_trophy(id_b):
				continue
			var room: int = absi(int(list[a]["x"]) - int(list[b]["x"])) - aquarium.trophy_half_width(id_a) - aquarium.trophy_half_width(id_b)
			assert_true(room >= 0, "%s: %s and %s do not overlap (room %d)" % [label, id_a, id_b, room])


func test_the_trophy_row_numbers_are_data_and_the_eight_home_places_do_not_overlap() -> bool:
	var aquarium: Aquarium = _new()
	var balance: Balance = aquarium.balance
	assert_true(balance.has("aquarium_trophy_scale") and balance.has("aquarium_trophy_y"), "the two row numbers are in balance.json")
	assert_true(is_equal_approx(aquarium.trophy_scale(), 0.62), "trophies at 0.62 of the decor scale")
	assert_eq(aquarium.trophy_y(), 893, "the back row at y 893")
	assert_true(aquarium.trophy_y() > Aquarium.SAND_TOP and aquarium.trophy_y() < Aquarium.FLOOR_Y, "on the back edge of the sand, behind the floor line")
	assert_true(is_equal_approx(aquarium.draw_scale("kelp"), 1.0), "decor keeps its scale")
	var spots: Array[Vector2i] = []
	for item_id: String in aquarium.trophy_ids():
		assert_eq(aquarium.home_x(item_id), int(HOMES[item_id]), "%s has its home x in aquarium.json" % item_id)
		var half: int = aquarium.trophy_half_width(item_id)
		assert_true(half > 0 and half < roundi(aquarium.width_percent(item_id) * 5.0 * 1.5), "%s: half width %d follows the scale" % [item_id, half])
		var home: int = aquarium.home_x(item_id)
		assert_true(home - half >= 0 and home + half <= 1000, "%s: its home keeps it inside the tank" % item_id)
		for spot: Vector2i in spots:
			assert_true(absi(spot.x - home) >= half + spot.y, "%s: its home place does not overlap another" % item_id)
		spots.append(Vector2i(home, half))
	assert_eq(aquarium.home_x("kelp"), -1, "decor has no home x")
	return _finish()


func test_all_eight_trophies_auto_place_at_their_home_places_on_the_back_row() -> bool:
	var aquarium: Aquarium = _new(5000)
	# The player's decor first: it no longer pushes the trophies about.
	for item_id: String in ["mossy_rock", "kelp", "giant_clam", "sea_arch", "anchor", "seagrass"]:
		aquarium.tap_card(item_id)
	aquarium.store.tiers_paid = 255
	assert_eq(aquarium.place_new_trophies().size(), 8, "eight trophies placed")
	for placement: Dictionary in aquarium.placements():
		var item_id: String = String(placement["id"])
		if not aquarium.is_trophy(item_id):
			assert_eq(int(placement["y"]), Aquarium.FLOOR_Y, "%s stays at 950" % item_id)
			continue
		assert_eq(int(placement["x"]), int(HOMES[item_id]), "%s at its home x" % item_id)
		assert_eq(int(placement["y"]), 893, "%s on the back row" % item_id)
	_assert_no_trophy_overlap(aquarium, "auto-placed")
	return _finish()


func test_place_from_the_card_uses_the_home_x_or_the_freest_x_when_a_trophy_covers_it() -> bool:
	var aquarium: Aquarium = _new()
	aquarium.store.tiers_paid = 0b101
	aquarium.store.trophy_seen = 0b101
	# A big floor item on trophy_1's home: floor decor does not count.
	aquarium.store.set_owned_count("mossy_rock", 1)
	aquarium.place_from_storage("mossy_rock")
	aquarium.move(0, 70, 0)
	var first: Dictionary = aquarium.tap_card("trophy_1")
	assert_eq(first["tap"], Aquarium.Tap.TROPHY_PLACED, "placed from the card")
	assert_eq(int(aquarium.placement_at(int(first["index"]))["x"]), 70, "at its home x, the rock does not count")
	# trophy_1 dragged onto trophy_3's home: trophy_3 goes to the freest x.
	aquarium.move(int(first["index"]), 178, 0)
	assert_eq(int(aquarium.placement_at(int(first["index"]))["y"]), 893, "a drag keeps the trophy on the row")
	var third: Dictionary = aquarium.tap_card("trophy_3")
	var x: int = int(aquarium.placement_at(int(third["index"]))["x"])
	assert_true(x != 178, "its home is covered, so not there (%d)" % x)
	var spots: Array[Vector2i] = [Vector2i(178, aquarium.trophy_half_width("trophy_1"))]
	assert_eq(x, aquarium.trophy_free_x("trophy_3", spots), "at the freest x of the row")
	assert_true(x > 600, "the far side of the row (%d)" % x)
	_assert_no_trophy_overlap(aquarium, "card")
	# A floor item's free x no longer counts the trophies.
	var empty: Aquarium = _new()
	var free_in_empty: int = empty.free_x("kelp")
	var with_trophies: Aquarium = _new()
	with_trophies.store.tiers_paid = 255
	with_trophies.place_new_trophies()
	assert_eq(with_trophies.free_x("kelp"), free_in_empty, "floor decor ignores the trophies")
	return _finish()


func test_an_old_save_with_eight_trophies_moves_them_into_the_row_once() -> bool:
	var old: Array[Dictionary] = _write_old_save(["trophy_1", "trophy_2", "trophy_3", "trophy_4", "trophy_5", "trophy_6", "trophy_7", "trophy_8"],
			["mossy_rock", "kelp", "anchor", "giant_clam", "pebbles", "seagrass"])
	var aquarium: Aquarium = _load_saved()
	var list: Array[Dictionary] = aquarium.placements()
	assert_eq(list.size(), old.size(), "no placement lost or added")
	var seen: Dictionary = {}
	for index: int in range(list.size()):
		var item_id: String = String(list[index]["id"])
		assert_eq(item_id, String(old[index]["id"]), "the order is kept")
		assert_true(not seen.has(item_id), "%s once" % item_id)
		seen[item_id] = true
		if aquarium.is_trophy(item_id):
			assert_eq(int(list[index]["y"]), 893, "%s on the row" % item_id)
		else:
			assert_eq(list[index], old[index], "%s untouched" % item_id)
	_assert_no_trophy_overlap(aquarium, "old save")
	# The file holds the new row.
	var saved: Array[Dictionary] = _reload(aquarium).placements()
	assert_eq(saved, list, "saved at once")
	# A second load changes nothing.
	var again: Aquarium = _load_saved()
	assert_true(not again.settle_trophy_row(), "nothing left to settle")
	assert_eq(again.placements(), list, "the second load changes nothing")
	return _finish()


func test_an_old_save_keeps_a_trophy_that_does_not_overlap_where_it_stood() -> bool:
	_remove(PROGRESS_PATH)
	var file: ConfigFile = ConfigFile.new()
	file.set_value("meta", "version", 5)
	file.set_value("climb", "tiers_paid", 0b111)
	file.set_value("aquarium", "trophy_seen", 0b111)
	file.set_value("aquarium", "placed_count", 3)
	file.set_value("aquarium", "p_1", "trophy_1,500,950")
	file.set_value("aquarium", "p_2", "trophy_2,520,950")
	file.set_value("aquarium", "p_3", "trophy_3,300,950")
	file.save(PROGRESS_PATH)
	var aquarium: Aquarium = _load_saved()
	var list: Array[Dictionary] = aquarium.placements()
	assert_eq(int(list[2]["x"]), 300, "trophy_3 overlapped nothing: it keeps its x")
	assert_eq(int(list[0]["x"]), 70, "trophy_1 overlapped trophy_2: home")
	assert_eq(int(list[1]["x"]), 930, "trophy_2 overlapped trophy_1: home")
	for placement: Dictionary in list:
		assert_eq(int(placement["y"]), 893, "all on the row")
	return _finish()


func test_an_old_save_with_one_trophy_put_away_keeps_it_put_away() -> bool:
	var ids: Array[String] = ["trophy_1", "trophy_2", "trophy_3", "trophy_4", "trophy_6", "trophy_7", "trophy_8"]
	_write_old_save(ids)
	var aquarium: Aquarium = _load_saved()
	assert_eq(aquarium.placement_count(), 7, "seven placed")
	assert_eq(aquarium.placed_count("trophy_5"), 0, "trophy_5 stays put away")
	assert_eq(aquarium.card_state("trophy_5"), Aquarium.CardState.TROPHY_STORAGE, "in storage")
	assert_true(aquarium.place_new_trophies().is_empty(), "the open places nothing")
	assert_true(not aquarium.has_unseen_trophy(), "no dot")
	for placement: Dictionary in aquarium.placements():
		assert_eq(int(placement["y"]), 893, "%s on the row" % placement["id"])
	_assert_no_trophy_overlap(aquarium, "one put away")
	assert_eq(_reload(aquarium).placed_count_of("trophy_5"), 0, "and in the file")
	return _finish()


func test_after_the_move_a_drag_keeps_y_and_the_move_never_runs_again() -> bool:
	_write_old_save(["trophy_1", "trophy_2", "trophy_3", "trophy_4", "trophy_5", "trophy_6", "trophy_7", "trophy_8"])
	var aquarium: Aquarium = _load_saved()
	# The player drags trophy_1 right onto trophy_3 (overlap is allowed).
	var first: int = -1
	var third_x: int = 0
	for index: int in range(aquarium.placement_count()):
		var placement: Dictionary = aquarium.placement_at(index)
		if placement["id"] == "trophy_1":
			first = index
		elif placement["id"] == "trophy_3":
			third_x = int(placement["x"])
	assert_true(aquarium.move(first, third_x, 100), "dragged")
	var dragged: Dictionary = aquarium.placement_at(first)
	assert_eq(int(dragged["y"]), 893, "a drag keeps y on the row")
	assert_eq(int(dragged["x"]), third_x, "and x where the player put it")
	var after: Array[Dictionary] = aquarium.placements()
	var again: Aquarium = _load_saved()
	assert_eq(again.placements(), after, "the next load does not move it back")
	return _finish()


# --- AC-5, AC-6: residents -------------------------------------------------------------

func test_a_new_install_has_no_resident_and_each_unlocked_entry_adds_exactly_one() -> bool:
	var aquarium: Aquarium = _new()
	assert_true(aquarium.residents().is_empty(), "a new install shows none")
	aquarium.economy.unlock_book_entry(3)
	aquarium.economy.unlock_book_entry(7)
	assert_eq(aquarium.residents(), [7, 3], "one per unlocked entry, the largest first (drawn behind)")
	for size: int in range(1, 12):
		aquarium.economy.unlock_book_entry(size)
	assert_eq(aquarium.residents().size(), 11, "11 entries, 11 residents")
	return _finish()


## SOU-231 (phase2-design.md 7, row "test_aquarium.gd 349 to 365"): was lanes 0.12 /
## 0.45 / 0.78, speeds 5 and 3, start (s x 9) mod 100 and the direction by parity (the
## m4 2.3 rule). Now the values of the table of 3.2 for sizes 1, 6 and 11; "two runs,
## one picture" is kept.
func test_the_resident_layout_follows_the_table_of_3_2_and_depends_only_on_the_size() -> bool:
	var aquarium: Aquarium = _new()
	var plankton: Dictionary = aquarium.resident_layout(1)
	var turtle: Dictionary = aquarium.resident_layout(6)
	var blue_whale: Dictionary = aquarium.resident_layout(11)
	assert_true(is_equal_approx(float(plankton["lane"]), 0.100), "plankton on lane 0.100 (%s)" % plankton)
	assert_true(is_equal_approx(float(plankton["speed"]), 6.0), "plankton at 6 %% of the width per second")
	assert_eq(int(plankton["direction"]), 1, "plankton swims right")
	assert_true(is_equal_approx(float(plankton["start_x"]), 20.0), "plankton starts at 20 %%")
	assert_true(is_equal_approx(float(plankton["scale"]), 0.75), "plankton at the Small scale 0.75")
	assert_true(is_equal_approx(float(turtle["lane"]), 0.345) and is_equal_approx(float(turtle["speed"]), 5.0), "the turtle on lane 0.345 at 5 %%/s")
	assert_true(int(turtle["direction"]) == 1 and is_equal_approx(float(turtle["start_x"]), 62.0), "the turtle swims right from 62 %%")
	assert_true(is_equal_approx(float(turtle["scale"]), 0.6), "the turtle at the Medium scale 0.6")
	assert_true(is_equal_approx(float(blue_whale["lane"]), 0.880) and is_equal_approx(float(blue_whale["speed"]), 3.0), "the blue whale on lane 0.880 at 3 %%/s")
	# Board on SOU-231 (2026-12-17), spec 3.2 start_x row: was 87 (behind the front coral).
	assert_true(int(blue_whale["direction"]) == -1 and is_equal_approx(float(blue_whale["start_x"]), 41.0), "the blue whale swims left from 41 %%")
	assert_true(is_equal_approx(float(blue_whale["scale"]), 0.46), "the blue whale at the Giant scale 0.46")
	assert_eq(aquarium.resident_layout(4), _new().resident_layout(4), "two runs, one picture")
	return _finish()


## SOU-231 (phase2-design.md 7, row "test_aquarium.gd 368 to 388"): was "size 1 starts at
## 9 %, reaches 94 % after 17 s at 5 %/s" with a half width of 6. Now size 1 starts at
## 20 %, goes right at 6 %/s and turns at high_1 = 94.3 % (the row R1's turn point with
## the Classic bodies: crab 90 px of 952 = 9.45 %, / 2 + 1); it stays inside the row span;
## Reduce Motion is kept.
func test_residents_turn_at_the_row_turn_points_stay_inside_and_stand_still_under_reduce_motion() -> bool:
	var aquarium: Aquarium = _new()
	var widths: Dictionary = {1: 49.0 / 9.52, 3: 90.0 / 9.52}
	var low: float = aquarium.row_turn_low(1, widths)
	assert_true(absf(low - 5.73) <= 0.01, "R1 turns at the crab's half width + 1 %% (%.2f)" % low)
	assert_true(is_equal_approx(aquarium.row_turn_low(3, widths), low), "the crab shares the plankton's turn points")
	var high: float = 100.0 - low
	var early: Dictionary = aquarium.resident_state(1, 1.0, low)
	assert_true(is_equal_approx(float(early["x"]), 26.0) and int(early["direction"]) == 1, "heading right at 26 %% after 1 s (%.2f)" % float(early["x"]))
	var to_wall: float = (high - 20.0) / 6.0
	var at_wall: Dictionary = aquarium.resident_state(1, to_wall, low)
	assert_true(absf(float(at_wall["x"]) - 94.27) <= 0.01, "it reaches high_1 = 94.3 %% (%.2f)" % float(at_wall["x"]))
	var back: Dictionary = aquarium.resident_state(1, to_wall + 1.0, low)
	assert_eq(int(back["direction"]), -1, "and turns round")
	assert_true(float(back["turn"]) < Aquarium.TURN_S + 1.0 and float(back["turn"]) >= 0.0, "the eyes are easing")
	assert_true(absf(float(back["x"]) - (high - 6.0)) <= 0.01, "swimming back (%.2f)" % float(back["x"]))
	for tick: int in range(0, 1200):
		var state: Dictionary = aquarium.resident_state(2, float(tick) * 0.1, low)
		assert_true(float(state["x"]) >= low - 0.001 and float(state["x"]) <= high + 0.001, "size 2 stays inside the row span at %d" % tick)
		assert_true(absf(float(state["bob"])) <= 0.0201, "the bob is 2 %% of the water height")
	var half: float = low
	var still_a: Dictionary = aquarium.resident_state(5, 0.0, half, true)
	var still_b: Dictionary = aquarium.resident_state(5, 30.0, half, true)
	assert_eq(still_a, still_b, "Reduce Motion: it stands at its start x with no bob")
	assert_true(is_equal_approx(float(still_a["bob"]), 0.0), "no bob")
	return _finish()


# --- AC-19 to AC-22: save, isolation ----------------------------------------------------

func test_owned_items_placements_backdrop_and_seen_bits_survive_a_restart() -> bool:
	var aquarium: Aquarium = _new(1000)
	aquarium.tap_card("kelp")
	aquarium.tap_card("kelp")
	aquarium.tap_card("kelp")
	aquarium.tap_card("deep_blue")
	aquarium.store.tiers_paid = 1
	aquarium.place_new_trophies()
	var saved: ProgressStore = _reload(aquarium)
	assert_eq(saved.owned_count("kelp"), 3, "owned")
	assert_eq(saved.placed_count_of("kelp"), 3, "placed")
	assert_eq(saved.aquarium_backdrop, "deep_blue", "backdrop")
	assert_true(saved.is_trophy_seen(1), "seen bit")
	assert_eq(saved.coins, aquarium.coins(), "balance")
	return _finish()


func test_the_aquarium_changes_no_number_of_play_and_the_balance_never_leaves_its_range() -> bool:
	var empty: Aquarium = _new(0)
	var full: Aquarium = _new(99999)
	for item_id: String in full.item_ids():
		for _copy: int in range(4):
			full.tap_card(item_id)
	var empty_gold: int = empty.economy.coins_for_game(1200, 7, 0)
	var full_gold: int = full.economy.coins_for_game(1200, 7, 0)
	assert_eq(empty_gold, full_gold, "the coin formula is the same")
	assert_eq(full.economy.price("pop"), empty.economy.price("pop"), "power-up prices are the same")
	assert_eq(full.balance.get_int("coins_max"), 99999, "the cap")
	assert_true(full.coins() >= 0 and full.coins() <= 99999, "the balance stays in range after buying all")
	var poor: Aquarium = _new(5)
	for item_id: String in poor.item_ids():
		poor.tap_card(item_id)
	assert_true(poor.coins() >= 0, "never below 0")
	return _finish()


func test_reset_progress_clears_the_aquarium_with_the_rest() -> bool:
	var aquarium: Aquarium = _new(300)
	aquarium.tap_card("anchor")
	aquarium.tap_card("sunset_reef")
	aquarium.economy.reset_progress()
	assert_eq(aquarium.placement_count(), 0, "the tank is empty")
	assert_eq(aquarium.owned("anchor"), 0, "nothing owned")
	assert_eq(aquarium.active_backdrop(), "blue_lagoon", "the default backdrop")
	assert_eq(_reload(aquarium).placement_count(), 0, "and the saved file holds no placement")
	return _finish()
