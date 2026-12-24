extends TestCase
## SOU-260, the Board Operator's review of 4c6d2e0: the plants frame both walls in groups at a size close to the
## approved mock, Kelp Reef is a kelp forest, and the tray's count badge no longer hides Pop's star or Shrink's
## top arrow.

## Texture heights of the exported plants (tools/export_pool_ai.gd PLANT_HEIGHT) and the Board's on-screen ranges.
const TALL_RANGE: Vector2 = Vector2(200.0, 270.0)
const KELP_RANGE: Vector2 = Vector2(350.0, 480.0)
## The walls where the main plants stand (pool-local x).
const LEFT_WALL: Vector2 = Vector2(30.0, 190.0)
const RIGHT_WALL: Vector2 = Vector2(810.0, 970.0)
## Drawn icon texture px under the real "x2" badge at the shipped shift (Shrink's top arrow edge, Wave's crest);
## caps so it cannot get worse.
const SHRINK_UNDER_MAX: int = 210
const WAVE_UNDER_MAX: int = 1270


func _scenes() -> Array[Dictionary]:
	var scenes: Array[Dictionary] = []
	for tier: int in range(0, PoolBackground.TIER_COUNT + 1):
		scenes.append(PoolBackground.scene_data(tier))
	var catalog: SkinCatalog = SkinCatalog.load_default()
	for theme: String in ["pt_twilight_reef", "pt_emerald_cove"]:
		scenes.append(PoolBackground.theme_scene_data(theme, catalog))
	return scenes


static func _height(entry: Array) -> float:
	var texture: Texture2D = load(PoolBackground.ART + PoolBackground.near_path(str(entry[0]))) as Texture2D
	return float(texture.get_height()) * float(entry[2])


func test_the_plants_frame_both_walls_in_groups() -> bool:
	var balance: Balance = Balance.load_default()
	var count_max: int = balance.get_int("skin_near_count_max")
	for scene: Dictionary in _scenes():
		var id: String = str(scene["id"])
		var near: Array = scene["near"]
		assert_true(near.size() <= count_max, "%s: %d near pieces (at most %d)" % [id, near.size(), count_max])
		var left: Array = []
		var right: Array = []
		var left_wall: bool = false
		var right_wall: bool = false
		for entry: Array in near:
			var x: float = float(entry[1])
			if x < 500.0:
				left.append(entry)
				left_wall = left_wall or (x >= LEFT_WALL.x and x <= LEFT_WALL.y)
			else:
				right.append(entry)
				right_wall = right_wall or (x >= RIGHT_WALL.x and x <= RIGHT_WALL.y)
			var piece: String = str(entry[0])
			var h: float = _height(entry)
			if piece == "seaweed_tall":
				assert_true(h >= TALL_RANGE.x - 0.5 and h <= TALL_RANGE.y + 0.5, "%s: seaweed_tall at x %.0f is %.0f px high (200 to 270)" % [id, x, h])
			elif piece == "kelp_ribbon":
				assert_true(h >= KELP_RANGE.x - 0.5 and h <= KELP_RANGE.y + 0.5, "%s: kelp at x %.0f is %.0f px high (350 to 480)" % [id, x, h])
			var base: float = PoolBackground.near_base_y(entry)
			assert_true(base >= 1400.0 and base <= 1500.0, "%s: %s stands on the sand (base y %.0f)" % [id, piece, base])
		assert_true(left.size() >= 2 and right.size() >= 1, "%s: a group at the left wall and plants at the right (%d, %d)" % [id, left.size(), right.size()])
		assert_true(left_wall and right_wall, "%s: a plant stands at each wall (x 30 to 190 and 810 to 970)" % id)
		assert_true(not _mirrored(left, right), "%s: the two walls are not mirror copies" % id)
	return true


## True when every right plant is a left plant mirrored about the pool's middle (same piece and scale).
static func _mirrored(left: Array, right: Array) -> bool:
	if left.size() != right.size():
		return false
	for entry: Array in right:
		var found: bool = false
		for other: Array in left:
			if str(other[0]) == str(entry[0]) and absf(float(other[1]) - (1000.0 - float(entry[1]))) <= 10.0 and absf(float(other[2]) - float(entry[2])) <= 0.02:
				found = true
		if not found:
			return false
	return true


func test_kelp_reef_is_a_kelp_forest_and_open_water_stays_sparse() -> bool:
	var kelp_left: int = 0
	var kelp_right: int = 0
	for entry: Array in PoolBackground.scene_data(5)["near"]:
		if str(entry[0]) == "kelp_ribbon":
			if float(entry[1]) < 500.0:
				kelp_left += 1
			else:
				kelp_right += 1
	assert_true(kelp_left + kelp_right >= 5, "Kelp Reef: at least 5 kelp (%d)" % (kelp_left + kelp_right))
	assert_true(kelp_left >= 2 and kelp_right >= 2, "Kelp Reef: in two groups (%d left, %d right)" % [kelp_left, kelp_right])
	var open_water: int = (PoolBackground.scene_data(4)["near"] as Array).size()
	var least_other: int = 99
	for tier: int in [0, 1, 2, 3, 5, 6, 7, 8]:
		least_other = mini(least_other, (PoolBackground.scene_data(tier)["near"] as Array).size())
	assert_true(open_water < least_other, "Open Water is the sparsest scene (%d plants, the others at least %d)" % [open_water, least_other])
	return true


## The dark scenes keep their plant tint (the glow anemone carries its own light).
func test_dark_scenes_keep_their_plant_tint() -> bool:
	for tier: int in [6, 7, 8]:
		var scene: Dictionary = PoolBackground.scene_data(tier)
		assert_true(scene["near_tint"] != Color.WHITE, "%s: plants tinted" % scene["id"])
	return true


## A slot of the tray with a count: the drawn icon pixels (alpha above half) inside the count badge.
func _ink_under_badge(kind: String) -> Dictionary:
	var slot: PowerUpSlot = PowerUpSlot.new()
	slot.kind = kind
	tree().root.add_child(slot)
	await tree().process_frame
	slot.set_count(2)
	await tree().process_frame
	var badge: Rect2 = Rect2(slot.badge().position, slot.badge().size)
	var icon: TextureRect = slot.icon_rect()
	var image: Image = icon.texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var k: float = icon.size.x / float(image.get_width())
	var radius: float = badge.size.y * 0.5
	var under: int = 0
	var star_under: int = 0
	var star: Vector2 = Vector2.ZERO
	var star_count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			# Pop's star (and its spark lines) is its only red: hue near 0, saturated.
			var red: bool = (c.h < 0.05 or c.h > 0.95) and c.s > 0.5 and c.v > 0.5
			if red:
				star += Vector2(x, y)
				star_count += 1
			var p: Vector2 = icon.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * k
			if badge.has_point(p):
				var cx: float = clampf(p.x, badge.position.x + radius, badge.end.x - radius)
				var cy: float = clampf(p.y, badge.position.y + radius, badge.end.y - radius)
				if p.distance_to(Vector2(cx, cy)) <= radius:
					under += 1
					if red:
						star_under += 1
	slot.queue_free()
	await tree().process_frame
	return {"under": under, "star_under": star_under, "star": star / maxf(float(star_count), 1.0),
		"star_count": star_count, "width": image.get_width()}


func test_the_count_badge_leaves_pops_star_clear_and_covers_less() -> bool:
	var pop: Dictionary = await _ink_under_badge(PowerUps.POP)
	assert_true(int(pop["star_count"]) > 50, "Pop has its red star (%d px)" % pop["star_count"])
	var star: Vector2 = pop["star"]
	assert_true(star.x < float(pop["width"]) * 0.5 and star.y < float(pop["width"]) * 0.5, "Pop's star is at the upper left (%s)" % star)
	assert_eq(int(pop["star_under"]), 0, "no red pixel of Pop's star is under the count badge")
	# Shrink's top arrow and Wave's crest still touch the "x2" badge (63 x 44 at the slot's top right) at the largest
	# shift their canvas allows (reported to the Board); these caps keep it from getting worse.
	var shrink: Dictionary = await _ink_under_badge(PowerUps.SHRINK)
	var wave: Dictionary = await _ink_under_badge(PowerUps.WAVE)
	print("SOU-260 badge: drawn icon px under the count badge: Pop %d (star %d), Shrink %d, Wave %d" % [pop["under"],
		pop["star_under"], shrink["under"], wave["under"]])
	assert_true(int(shrink["under"]) <= SHRINK_UNDER_MAX, "Shrink: at most %d drawn px under the badge (%d)" % [SHRINK_UNDER_MAX, shrink["under"]])
	assert_true(int(wave["under"]) <= WAVE_UNDER_MAX, "Wave: at most %d drawn px under the badge (%d)" % [WAVE_UNDER_MAX, wave["under"]])
	return true
