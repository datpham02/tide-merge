extends TestCase
## SOU-275, Board self-test of main `053dcd2`: on the Merge effects tab the second line of
## the locked cards' condition ("Finish the Ocean Book", "Clear all 12 Event Maps") lay on
## the dark bottom rim of the card. The Board's rule: no text or icon of a Skins card
## touches the rim; every line sits on the plate's inner face with a clear gap to its edge
## and to the name above, the same look on every card of a tab.
##
## Every skin of the catalogue is shown on a real `SkinCard` (the game's theme, as the
## Skins screen draws it) in every state it can have, selected and not, and what the card
## DRAWS is measured, not the labels' boxes: each glyph's ink from the shaped text, placed
## as a Label places its lines, and each icon's opaque pixels where its TextureRect draws
## them. The plate's inner face is measured on the art (`SkinsTokens.CARD_FACE`): inside
## the edge line, a rounded rectangle.

const THEME_PATH: String = "res://assets/ui/theme.tres"
const PLATES: Array[String] = ["res://assets/ui/art/phase2/card_plate.png", "res://assets/ui/art/phase2/card_plate_selected.png", "res://assets/ui/art/phase2/card_plate_locked.png"]
## The Board's clear gap from drawn text to the face's edge and to the name above.
const GAP: float = 8.0

var PROGRESS_PATH: String = unique_user_path("test_skin_card_text_clear_progress.cfg")
var _holder: Control = null


func _begin() -> void:
	_remove_files()
	_holder = Control.new()
	_holder.theme = load(THEME_PATH) as Theme
	_holder.size = Vector2(1080.0, 1920.0)
	tree().root.add_child(_holder)


func _end() -> bool:
	if _holder != null:
		tree().root.remove_child(_holder)
		_holder.free()
		_holder = null
	_remove_files()
	return true


func _remove_files() -> void:
	for suffix: String in ["", ProgressStore.BAK_SUFFIX, ProgressStore.TMP_SUFFIX]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS_PATH + suffix))


## A store of a new player in memory (never saved; the path is this file's own).
func _fresh_skins() -> Skins:
	_remove_files()
	return Skins.new(ProgressStore.load_from(Balance.load_default(), PROGRESS_PATH))


## Every state `id` can have, as [name, Skins, expected action, is_fresh].
func _states(id: String) -> Array:
	var result: Array = []
	var catalog: SkinCatalog = _fresh_skins().catalog
	var category: String = catalog.category_of(id)
	if catalog.is_default(id):
		result.append(["equipped", _fresh_skins(), Skins.Action.EQUIPPED, false])
		# Another skin of the tab equipped: the default is owned, not equipped.
		var other: Skins = _fresh_skins()
		other.store.own_all_skins()
		for other_id: String in catalog.ids_in(category):
			if other_id != id and other.store.equip_skin(other_id):
				break
		result.append(["owned", other, Skins.Action.EQUIP, false])
	elif catalog.is_coin(id):
		var buy: Skins = _fresh_skins()
		buy.store.coins = catalog.price(id)
		result.append(["for sale", buy, Skins.Action.BUY, false])
		var poor: Skins = _fresh_skins()
		poor.store.coins = 0
		result.append(["can't afford", poor, Skins.Action.CANT_AFFORD, false])
		var owned: Skins = _fresh_skins()
		owned.store.set_skin_owned(id, true)
		result.append(["owned", owned, Skins.Action.EQUIP, false])
		var equipped: Skins = _fresh_skins()
		equipped.store.set_skin_owned(id, true)
		equipped.store.equip_skin(id)
		result.append(["equipped", equipped, Skins.Action.EQUIPPED, false])
	elif catalog.is_earned(id):
		result.append(["earned, locked", _fresh_skins(), Skins.Action.LOCKED, false])
		var earned: Skins = _fresh_skins()
		earned.store.unlock_all_earned_skins("2026-12-25")
		result.append(["owned", earned, Skins.Action.EQUIP, false])
		result.append(["new", earned, Skins.Action.EQUIP, true])
		var equipped: Skins = _fresh_skins()
		equipped.store.unlock_all_earned_skins("2026-12-25")
		equipped.store.equip_skin(id)
		result.append(["equipped", equipped, Skins.Action.EQUIPPED, false])
	return result


## C1: every skin, every state, selected and not: the name, the state line's icon and
## words and the locked condition are drawn on the plate's inner face, each glyph and the
## icon's opaque pixels at least 8 px from the face's edge (its rounded corners too), and
## the line under the name at least 8 px below the name's ink. Every state line of a tab
## is drawn at one size on one row (the Board: one common look across a tab's cards).
func test_every_card_draws_its_text_and_icons_on_the_inner_face_clear_of_the_rim() -> bool:
	_begin()
	var catalog: SkinCatalog = _fresh_skins().catalog
	var checked: int = 0
	var seen_locked: Dictionary = {}
	var looks: Dictionary = {}
	for id: String in catalog.ids():
		for entry: Array in _states(id):
			for selected: bool in [false, true]:
				var skins: Skins = entry[1]
				var tag: String = "%s (%s%s)" % [id, entry[0], ", selected" if selected else ""]
				assert_eq(skins.action_for(id), entry[2], "%s: the state was set up" % tag)
				var card: SkinCard = SkinCard.new()
				_holder.add_child(card)
				card.show_skin(skins, id, selected, entry[3])
				await tree().process_frame
				await tree().process_frame
				checked += _check_card(card, tag)
				if card.is_locked:
					seen_locked[id] = card.condition_lines_shown().size()
				else:
					# One look on a tab: the state text at one size, the line on one row.
					var category: String = catalog.category_of(id)
					if not looks.has(category):
						looks[category] = {}
					var line: Rect2 = card.state_line().get_rect()
					(looks[category] as Dictionary)["%d @ %.1f" % [card.state_label().get_theme_font_size("font_size"), line.get_center().y]] = true
				_holder.remove_child(card)
				card.free()
	assert_true(checked > 0, "cards were measured (%d)" % checked)
	assert_eq(looks.size(), catalog.category_ids().size(), "every tab's state lines were seen")
	for category: String in looks:
		assert_eq((looks[category] as Dictionary).size(), 1, "%s: every state line at one size on one row (size @ centre: %s)" % [category, (looks[category] as Dictionary).keys()])
	# The two cards of the Board's picture were measured with their two lines.
	for id: String in ["fx_pearl_shimmer", "fx_tide_ribbons"]:
		assert_eq(seen_locked.get(id, 0), 2, "%s: its locked condition is two lines" % id)
	return _end()


## Measures one card; returns 1.
func _check_card(card: SkinCard, tag: String) -> int:
	var face: Rect2 = SkinsTokens.CARD_FACE
	var radius: float = SkinsTokens.CARD_FACE_RADIUS
	var name_ink: Array[Rect2] = _label_ink(card, card.name_label())
	assert_true(not name_ink.is_empty(), "%s: the name's ink was measured" % tag)
	var below: Array[Rect2] = []
	if card.condition_label().visible:
		below = _label_ink(card, card.condition_label())
		assert_true(not below.is_empty(), "%s: the condition's ink was measured" % tag)
	elif card.state_line().visible:
		if card.state_icon().visible and card.state_icon().texture != null:
			below.append(_icon_ink(card, card.state_icon()))
		if card.state_label().visible:
			below.append_array(_label_ink(card, card.state_label()))
		assert_true(not below.is_empty(), "%s: the state line's ink was measured" % tag)
	var all: Array[Rect2] = name_ink.duplicate()
	all.append_array(below)
	var worst: float = INF
	for rect: Rect2 in all:
		worst = minf(worst, _clearance(rect, face, radius))
	assert_true(worst >= GAP - 0.01, "%s: everything drawn keeps %.0f px inside the inner face (closest %.1f px)" % [tag, GAP, worst])
	if not below.is_empty():
		var name_bottom: float = -INF
		for rect: Rect2 in name_ink:
			name_bottom = maxf(name_bottom, rect.end.y)
		var below_top: float = INF
		for rect: Rect2 in below:
			below_top = minf(below_top, rect.position.y)
		assert_true(below_top - name_bottom >= GAP - 0.01, "%s: %.0f px between the name's ink and the line under it (%.1f to %.1f)" % [tag, GAP, name_bottom, below_top])
	return 1


## The smallest distance from `rect`'s corners to the edge of the rounded rectangle `face`
## (negative when a corner is outside). The face is convex, so the corners are the
## rectangle's closest points to its edge.
static func _clearance(rect: Rect2, face: Rect2, radius: float) -> float:
	var worst: float = INF
	for point: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), rect.end]:
		worst = minf(worst, _point_clearance(point, face, radius))
	return worst


static func _point_clearance(point: Vector2, face: Rect2, radius: float) -> float:
	var inner: Rect2 = face.grow(-radius)
	var nearest: Vector2 = Vector2(clampf(point.x, inner.position.x, inner.end.x), clampf(point.y, inner.position.y, inner.end.y))
	if nearest != point and not (point.x >= inner.position.x and point.x <= inner.end.x) and not (point.y >= inner.position.y and point.y <= inner.end.y):
		# In a corner: the distance to the corner's arc.
		return radius - point.distance_to(nearest)
	return minf(minf(point.x - face.position.x, face.end.x - point.x), minf(point.y - face.position.y, face.end.y - point.y))


## Each drawn glyph of `label` as a rect in `card`'s space: the lines of its text shaped
## with its font, size and line spacing, placed as a Label places them (vertically
## centred in its box less its style's margins, each line aligned in the width).
func _label_ink(card: Control, label: Label) -> Array[Rect2]:
	var result: Array[Rect2] = []
	if not label.visible or label.text.is_empty():
		return result
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var spacing: float = float(label.get_theme_constant("line_spacing"))
	var style: StyleBox = label.get_theme_stylebox("normal")
	var ts: TextServer = TextServerManager.get_primary_interface()
	var origin: Vector2 = card.get_global_transform().affine_inverse() * label.get_global_rect().position
	var box: Rect2 = Rect2(origin, label.size)
	if style != null:
		box = Rect2(origin + Vector2(style.get_margin(SIDE_LEFT), style.get_margin(SIDE_TOP)), label.size - style.get_minimum_size())
	var shaped: Array[TextLine] = []
	var total: float = 0.0
	for text: String in label.text.split("\n"):
		var line: TextLine = TextLine.new()
		line.add_string(text, font, font_size)
		shaped.append(line)
		total += line.get_line_ascent() + line.get_line_descent()
	total += spacing * float(maxi(shaped.size() - 1, 0))
	var y: float = box.position.y
	if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y += (box.size.y - total) * 0.5
	elif label.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		y += box.size.y - total
	for line: TextLine in shaped:
		var baseline: float = y + line.get_line_ascent()
		var x: float = box.position.x
		var width: float = line.get_line_width()
		if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			x += (box.size.x - width) * 0.5
		elif label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			x += box.size.x - width
		for glyph: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
			var rid: RID = glyph.get("font_rid", RID())
			var advance: float = float(glyph.get("advance", 0.0))
			var glyph_offset: Vector2 = glyph.get("offset", Vector2.ZERO)
			if rid.is_valid():
				var key: Vector2i = Vector2i(int(glyph.get("font_size", font_size)), 0)
				var index: int = int(glyph.get("index", 0))
				var offset: Vector2 = ts.font_get_glyph_offset(rid, key, index)
				var size: Vector2 = ts.font_get_glyph_size(rid, key, index)
				if size.x > 0.0 and size.y > 0.0:
					result.append(Rect2(Vector2(x + glyph_offset.x + offset.x, baseline + glyph_offset.y + offset.y), size))
			x += advance
		y += line.get_line_ascent() + line.get_line_descent() + spacing
	return result


## The opaque pixels of a TextureRect's texture where it draws them (keep aspect,
## centred), in `card`'s space.
func _icon_ink(card: Control, icon: TextureRect) -> Rect2:
	var texture: Texture2D = icon.texture
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	var used: Rect2 = Rect2(image.get_used_rect())
	var tex_size: Vector2 = Vector2(image.get_size())
	var box: Vector2 = icon.size
	var factor: float = minf(box.x / tex_size.x, box.y / tex_size.y)
	var drawn: Vector2 = tex_size * factor
	var origin: Vector2 = card.get_global_transform().affine_inverse() * icon.get_global_rect().position
	var top_left: Vector2 = origin + (box - drawn) * 0.5
	return Rect2(top_left + used.position * factor, used.size * factor)


## C2: `CARD_FACE` is the art's inner face: inside it every plate is its face colour, and
## one pixel past its bottom edge (in the middle) is the edge line of each plate.
func test_the_inner_face_matches_the_plate_art() -> bool:
	var face: Rect2 = SkinsTokens.CARD_FACE
	for path: String in PLATES:
		var image: Image = (load(path) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		assert_eq(Vector2(image.get_size()), SkinsTokens.CARD, "%s: 232 x 280" % path.get_file())
		var middle: int = int(face.get_center().x)
		var inside: Color = image.get_pixel(middle, int(face.end.y) - 1)
		var edge: Color = image.get_pixel(middle, int(face.end.y) + 1)
		var rim: Color = image.get_pixel(middle, int(face.end.y) + 9)
		assert_true(inside.get_luminance() > 0.7, "%s: the face's last row is light (%s)" % [path.get_file(), inside])
		assert_true(edge.get_luminance() < inside.get_luminance() - 0.15, "%s: past it, the edge line (%s)" % [path.get_file(), edge])
		assert_true(rim.get_luminance() < 0.3, "%s: below, the dark rim (%s)" % [path.get_file(), rim])
		# The corner arc: just inside it is face, just outside it is edge or rim.
		var corner: Vector2 = Vector2(face.position.x + SkinsTokens.CARD_FACE_RADIUS, face.end.y - SkinsTokens.CARD_FACE_RADIUS)
		var out: Vector2 = corner + Vector2(-1.0, 1.0).normalized() * (SkinsTokens.CARD_FACE_RADIUS + 3.0)
		var into: Vector2 = corner + Vector2(-1.0, 1.0).normalized() * (SkinsTokens.CARD_FACE_RADIUS - 3.0)
		assert_true(image.get_pixel(int(into.x), int(into.y)).get_luminance() > image.get_pixel(int(out.x), int(out.y)).get_luminance() + 0.1, "%s: the face's corner is rounded by %.0f" % [path.get_file(), SkinsTokens.CARD_FACE_RADIUS])
	return true
