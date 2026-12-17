class_name HomeLayout
extends RefCounted
## Every rectangle of the Home screen (home-design.md 2.1 to 2.3, part 0 and 3) from
## two numbers: the width and the height between S_top and S_bot. Pure arithmetic, no
## node: the menu places its nodes from it and the tests check it on its own.
##
## Rectangles are in "layout" coordinates: x from the left screen edge, y from S_top
## (the top of `Safe/Layout`). Add S_top to get menu coordinates.

## Creature order of `creature_boxes` and `MenuOceanLife`: shark, crab, puffer, octopus, whale.
const CREATURE_SIZES: Array[int] = [9, 3, 5, 7, 10]
## Part 0.4: the body boxes of shark, crab, puffer and octopus (the whale's is HOME_WHALE_BOX).
const CREATURE_BOXES: Array[Vector2] = [Vector2(220.0, 200.0), Vector2(170.0, 150.0), Vector2(190.0, 190.0), Vector2(190.0, 190.0)]

var width: float = 0.0
var height: float = 0.0
var cx: float = 0.0
## The free height between the top bar and the Best panel (M of 1).
var middle: float = 0.0
var g_top: float = 0.0
var zone_height: float = 0.0
var logo_scale: float = 1.0
var whale_scale: float = 1.0
## Part 0.6: the tall layout (logo up to 1.25, whale 1.3, shark and puffer in the zone).
var tall: bool = false

## The Ranking button's touch area (TOUCH_MIN) and its 120 px art (part 0.2).
var ranking: Rect2
var ranking_art: Rect2
var coin_pill: Rect2
var plus: Rect2
var logo: Rect2
var zone: Rect2
## The Best panel at its base width; the panel may grow to HOME_BEST_MAX_WIDTH (part 0.3).
var best: Rect2
var play: Rect2
var levels: Rect2
var row: Rect2
var tiles: Array[Rect2] = []
## Body boxes in the order of CREATURE_SIZES (not grown by the keep-out margin).
var creatures: Array[Rect2] = []
## The splash in front of the whale's lower body (2.5 item 5).
var splash: Rect2


static func compute(layout_width: float, layout_height: float) -> HomeLayout:
	var layout: HomeLayout = HomeLayout.new()
	layout._compute(layout_width, layout_height)
	return layout


func _compute(layout_width: float, layout_height: float) -> void:
	width = layout_width
	height = layout_height
	cx = width * 0.5
	var half: float = float(UiTokens.HOME_COLUMN) * 0.5
	var bar: float = float(UiTokens.HOME_TOP_BAR)
	# Top bar (part 0.2, 2.1 items 2 and 2a).
	var side: float = float(UiTokens.HOME_RANKING_HIT)
	ranking = Rect2(cx - half, 0.0, side, side)
	ranking_art = Rect2(cx - half, 0.0, float(UiTokens.HOME_RANKING), float(UiTokens.HOME_RANKING))
	var pill: Vector2 = UiTokens.HOME_COIN_PILL
	coin_pill = Rect2(cx + half - pill.x, (bar - pill.y) * 0.5, pill.x, pill.y)
	var hit: float = float(UiTokens.HOME_PLUS_HIT)
	plus = Rect2(cx + half - hit, 0.0, hit, hit)
	# The bottom stack hangs from S_bot (2.1).
	var best_top: float = height - float(UiTokens.HOME_STACK)
	best = _centred(best_top, UiTokens.HOME_BEST)
	play = _centred(best.end.y + float(UiTokens.HOME_GAP_BEST_PLAY), UiTokens.HOME_PLAY)
	levels = _centred(play.end.y + float(UiTokens.HOME_GAP_PLAY_LEVELS), UiTokens.HOME_LEVELS)
	var tile: Vector2 = UiTokens.MENU_ROW5_BUTTON
	var gap: float = float(UiTokens.MENU_ROW5_GAP)
	var row_width: float = tile.x * 5.0 + gap * 4.0
	row = Rect2(cx - row_width * 0.5, levels.end.y + float(UiTokens.HOME_GAP_LEVELS_ROW), row_width, tile.y)
	tiles.clear()
	for index: int in range(5):
		tiles.append(Rect2(row.position.x + float(index) * (tile.x + gap), row.position.y, tile.x, tile.y))
	_middle_band(best_top - bar)
	var box: Vector2 = UiTokens.HOME_LOGO_BOX * logo_scale
	logo = Rect2(cx - box.x * 0.5, bar + g_top, box.x, box.y)
	zone = Rect2(0.0, logo.end.y, width, best_top - logo.end.y)
	_creatures()


## 2.2: the logo block and the creature zone share the middle band. Tall screens give
## 30 % of the extra to the gap above the logo (at most 160) and the rest to the zone;
## short ones take from the gap, then the zone, then the logo's scale.
## Part 0.6 (Board, 2026-12-17): once M holds the tall layout (whale 1.3, shark and puffer
## above crab and octopus), the zone keeps just that height, the logo grows to at most
## 1.25 and what is left goes above the logo: the water between the ribbon and the
## whale stays under HOME_WATER_MAX.
func _middle_band(free: float) -> void:
	middle = free
	tall = false
	var full: float = float(UiTokens.HOME_G_TOP) + UiTokens.HOME_LOGO_BOX.y + float(UiTokens.HOME_ZONE)
	g_top = float(UiTokens.HOME_G_TOP)
	zone_height = float(UiTokens.HOME_ZONE)
	logo_scale = 1.0
	var tall_zone: float = _tall_zone()
	var tall_need: float = float(UiTokens.HOME_G_TOP) + UiTokens.HOME_LOGO_BOX.y + tall_zone
	if free >= tall_need:
		tall = true
		zone_height = tall_zone
		logo_scale = minf(UiTokens.HOME_LOGO_SCALE_MAX, 1.0 + (free - tall_need) / UiTokens.HOME_LOGO_BOX.y)
		g_top = free - UiTokens.HOME_LOGO_BOX.y * logo_scale - zone_height
		return
	if free >= full:
		var extra: float = free - full
		g_top = minf(float(UiTokens.HOME_G_TOP) + extra * UiTokens.HOME_G_TOP_SHARE, float(UiTokens.HOME_G_TOP_MAX))
		zone_height = float(UiTokens.HOME_ZONE) + extra - (g_top - float(UiTokens.HOME_G_TOP))
		return
	var short: float = full - free
	var from_gap: float = minf(short, float(UiTokens.HOME_G_TOP - UiTokens.HOME_G_TOP_MIN))
	g_top -= from_gap
	short -= from_gap
	var from_zone: float = minf(short, float(UiTokens.HOME_ZONE - UiTokens.HOME_ZONE_MIN))
	zone_height -= from_zone
	short -= from_zone
	var logo_room: float = UiTokens.HOME_LOGO_BOX.y * (1.0 - UiTokens.HOME_LOGO_SCALE_MIN)
	logo_scale = (UiTokens.HOME_LOGO_BOX.y - minf(short, logo_room)) / UiTokens.HOME_LOGO_BOX.y


## 3, part 0.4 and 0.5: crab and octopus beside the whale, the whale centred on cx with
## its bottom HOME_WHALE_TUCK behind the Best panel's top (the panel hides it). Shark and
## puffer beside the logo, or on tall screens (0.6) above crab and octopus.
func _creatures() -> void:
	if not tall:
		# Scale rule of 3, the box now 290 high: the top stays 16 px under the logo.
		var room: float = zone.size.y + float(UiTokens.HOME_WHALE_TUCK) - float(UiTokens.HOME_WHALE_TOP_GAP)
		whale_scale = clampf(room / UiTokens.HOME_WHALE_BOX.y, UiTokens.HOME_WHALE_SCALE_MIN, 1.0)
	else:
		whale_scale = UiTokens.HOME_WHALE_SCALE_MAX
	var whale: Rect2 = _whale_rect(whale_scale)
	var crab: Rect2 = _beside_whale(1, cx - 350.0, 10.0, whale)
	var octopus: Rect2 = _beside_whale(3, cx + 375.0, 30.0, whale)
	var shark: Rect2
	var puffer: Rect2
	if tall:
		shark = _above(0, cx - 400.0, crab)
		puffer = _above(2, cx + 400.0, octopus)
	else:
		shark = Rect2(Vector2(cx - 400.0, logo.position.y + 0.42 * logo.size.y) - CREATURE_BOXES[0] * 0.5, CREATURE_BOXES[0])
		puffer = Rect2(Vector2(cx + 400.0, logo.position.y + 0.38 * logo.size.y) - CREATURE_BOXES[2] * 0.5, CREATURE_BOXES[2])
	creatures.clear()
	creatures.append_array([shark, crab, puffer, octopus, whale])
	# 2.5 item 5: the splash grows with the whale; its bottom stays 8 px over the panel,
	# so its waterline crosses the whale's lower body, under the mouth.
	var splash_size: Vector2 = UiTokens.HOME_SPLASH * whale_scale
	splash = Rect2(cx - splash_size.x * 0.5, best.position.y - float(UiTokens.HOME_SPLASH_GAP) - splash_size.y, splash_size.x, splash_size.y)


## The empty water in the centre column: from the logo block's bottom (the ribbon) to
## the whale's top (part 0.6).
func water() -> float:
	return creatures[4].position.y - logo.end.y


func _whale_rect(scale: float) -> Rect2:
	var size: Vector2 = UiTokens.HOME_WHALE_BOX * scale
	var bottom: float = best.position.y + float(UiTokens.HOME_WHALE_TUCK)
	return Rect2(cx - size.x * 0.5, bottom - size.y, size.x, size.y)


## Crab or octopus: centred on `x`, `rise` above the whale's centre; the keep-out of the
## Best panel wins (its grown box ends at least 4 px above the panel).
func _beside_whale(index: int, x: float, rise: float, whale: Rect2) -> Rect2:
	var size: Vector2 = CREATURE_BOXES[index]
	var margin: float = float(UiTokens.HOME_CREATURE_MARGIN)
	var y: float = minf(whale.get_center().y - rise, best.position.y - margin - 4.0 - size.y * 0.5)
	return Rect2(Vector2(x, y) - size * 0.5, size)


## Shark or puffer on a tall screen: centred on `x`, its grown box HOME_TALL_GAP above
## the grown box of the creature `below`.
func _above(index: int, x: float, below: Rect2) -> Rect2:
	var size: Vector2 = CREATURE_BOXES[index]
	var margin: float = float(UiTokens.HOME_CREATURE_MARGIN)
	var bottom: float = below.position.y - 2.0 * margin - float(UiTokens.HOME_TALL_GAP)
	return Rect2(x - size.x * 0.5, bottom - size.y, size.x, size.y)


## The zone height the tall layout needs: from the highest grown creature box (whale at
## 1.3) to the Best panel's top, plus HOME_TALL_GAP under the logo.
func _tall_zone() -> float:
	var margin: float = float(UiTokens.HOME_CREATURE_MARGIN)
	var whale: Rect2 = _whale_rect(UiTokens.HOME_WHALE_SCALE_MAX)
	var top: float = whale.position.y - margin
	top = minf(top, _above(0, cx - 400.0, _beside_whale(1, cx - 350.0, 10.0, whale)).position.y - margin)
	top = minf(top, _above(2, cx + 400.0, _beside_whale(3, cx + 375.0, 30.0, whale)).position.y - margin)
	return best.position.y - top + float(UiTokens.HOME_TALL_GAP)


func _centred(top: float, size: Vector2) -> Rect2:
	return Rect2(cx - size.x * 0.5, top, size.x, size.y)
