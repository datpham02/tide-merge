class_name ResultKit
extends RefCounted
## Builders and placement shared by Game Over and the level results
## (phase4-screens.md 1.2, 2, 3; SOU-245). Every element of those modals sits at a
## fixed box measured from the panel's top-left corner (the tables give x from cx and
## y from p; the panel's left is cx - 476), so a box here is a Rect2 in the panel.
## Static art is a TextureRect node; labels are placed again whenever their font size
## changes (a Label is never left at a stale height).

const PLAY_ART: Texture2D = preload("res://assets/ui/art/home/home_play.png")
const PLAY_PRESSED_ART: Texture2D = preload("res://assets/ui/art/home/home_play_pressed.png")
const BACK_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back.png")
const BACK_PRESSED_ART: Texture2D = preload("res://assets/ui/art/phase2/button_back_pressed.png")
const PANEL_ART: Texture2D = preload("res://assets/ui/art/phase2/panel_cream.png")
const SPARKLE_ART: Texture2D = preload("res://assets/ui/art/phase2/sparkle.png")

## The panel fits what it shows (Board, SOU-245 render review, 2026-12-20): the button
## column keeps its place above the panel's bottom (S_bot), the content stacks from the
## top with the rows that are not shown taken out, and the panel's top comes down so the
## content ends this far above the first button; the banner follows the top.
const CONTENT_TO_BUTTONS: float = 32.0
## When the content ends with an ad row, it stays 48 above the first button (1.2).
const AD_TO_BUTTONS: float = 48.0


## The panel (anchored to the bottom, growing up) is `height` tall; its bottom stays.
static func set_panel_height(panel: Control, height: float) -> void:
	panel.offset_top = -height


## `text` with each digit replaced by the widest digit of `font` at `font_size`: no number
## with as many digits is wider (a count-up passes through all of them).
static func widest_digits(text: String, font: Font, font_size: int) -> String:
	var widest: String = "0"
	var widest_px: float = -1.0
	for digit: String in "0123456789":
		var width: float = font.get_string_size(digit, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		if width > widest_px:
			widest_px = width
			widest = digit
	var out: String = ""
	for character: String in text:
		out += widest if character >= "0" and character <= "9" else character
	return out


## The box of a table row: `x_from_cx` is the left edge measured from cx (the panel's
## centre), `y` the top measured from p.
static func box(x_from_cx: float, y: float, width: float, height: float) -> Rect2:
	return Rect2(UiTokens.MODAL_PANEL_WIDTH * 0.5 + x_from_cx, y, width, height)


## A full-width row of the inner column (856 at cx - 428).
static func row(y: float, height: float, width: float = UiTokens.MODAL_INNER) -> Rect2:
	return box(-width * 0.5, y, width, height)


static func place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## A label in `rect`: its width is the box's, its height the box's or its line's when
## that is taller, centred on the box either way.
static func place_label(label: Label, rect: Rect2) -> void:
	label.size = Vector2(rect.size.x, 0.0)
	var height: float = maxf(rect.size.y, label.get_combined_minimum_size().y)
	label.size = Vector2(rect.size.x, height)
	label.position = Vector2(rect.position.x, rect.get_center().y - height * 0.5)


static func make_label(node_name: String, text: String, font_size: int, colour: Color = UiTokens.NAVY) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_constant_override("shadow_offset_y", 0)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.0))
	return label


static func make_icon(node_name: String, texture: Texture2D, side: float) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.name = node_name
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2.ONE * side
	icon.size = Vector2.ONE * side
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return icon


## An HBox that centres its children as one group in its rect (items 4, 6b, 7 ...).
static func make_group(node_name: String, gap: int) -> HBoxContainer:
	var group: HBoxContainer = HBoxContainer.new()
	group.name = node_name
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", gap)
	return group


## A group's children are placed again (a label inside changed its text or size).
static func refresh_group(group: Container, rect: Rect2) -> void:
	group.size = Vector2(rect.size.x, 0.0)
	var height: float = maxf(rect.size.y, group.get_combined_minimum_size().y)
	group.size = Vector2(rect.size.x, height)
	group.position = Vector2(rect.position.x, rect.get_center().y - height * 0.5)
	group.queue_sort()


## The largest font from `largest` down to `smallest` in `step`s at which `text` fits
## `width` px on one line.
static func fit_font(label: Label, text: String, largest: int, smallest: int, width: float, step: int = 2) -> int:
	var font: Font = label.get_theme_font("font")
	var fitted: int = largest
	while fitted > smallest and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > width:
		fitted -= step
	return maxi(fitted, smallest)


## The cream panel `panel_cream` (nine-patch 60 / 60 / 60 / 72).
static func make_panel_art(node_name: String) -> NinePatchRect:
	var art: NinePatchRect = NinePatchRect.new()
	art.name = node_name
	art.texture = PANEL_ART
	art.patch_margin_left = int(UiTokens.MODAL_PANEL_MARGINS.x)
	art.patch_margin_top = int(UiTokens.MODAL_PANEL_MARGINS.y)
	art.patch_margin_right = int(UiTokens.MODAL_PANEL_MARGINS.z)
	art.patch_margin_bottom = int(UiTokens.MODAL_PANEL_MARGINS.w)
	return art


## The gold primary of a modal (1.2): `home_play`, 856 x 184, label 84, icon 72, one
## centred group. Configured before it enters the tree (`HomeArtButton` reads it then).
static func make_primary(node_name: String, text: String, icon: Texture2D) -> HomeArtButton:
	var button: HomeArtButton = _art_button(node_name, text, icon, UiTokens.MODAL_PRIMARY_FONT, UiTokens.MODAL_PRIMARY_ICON)
	button.normal_art = PLAY_ART
	button.pressed_art = PLAY_PRESSED_ART
	button.art_margins = UiTokens.PLAY_PLATE_MARGINS
	button.content_margins = UiTokens.PLAY_PLATE_CONTENT
	button.pressed_brightness = UiTokens.HOME_PRESSED_PLAY
	button.sink_px = UiTokens.HOME_SINK
	button.custom_minimum_size = Vector2(0.0, UiTokens.BUTTON_HEIGHT_PRIMARY)
	button.set_meta("plate", "home_play")
	return button


## A cream secondary of a modal (1.2): `button_back`, 856 x 136, label 64, icon 56.
static func make_secondary(node_name: String, text: String, icon: Texture2D) -> HomeArtButton:
	var button: HomeArtButton = _art_button(node_name, text, icon, UiTokens.MODAL_SECONDARY_FONT, UiTokens.MODAL_SECONDARY_ICON)
	button.normal_art = BACK_ART
	button.pressed_art = BACK_PRESSED_ART
	button.art_margins = UiTokens.BACK_PLATE_MARGINS
	button.content_margins = UiTokens.BACK_PLATE_CONTENT
	button.pressed_brightness = UiTokens.HOME_PRESSED
	button.sink_px = UiTokens.HOME_SINK
	button.custom_minimum_size = Vector2(0.0, UiTokens.ICON_BUTTON)
	button.set_meta("plate", "button_back")
	return button


static func _art_button(node_name: String, text: String, icon: Texture2D, font_size: int, icon_side: int) -> HomeArtButton:
	var button: HomeArtButton = HomeArtButton.new()
	button.name = node_name
	button.text = text
	button.icon = icon
	button.expand_icon = true
	button.gold_focus = false
	button.centred_group = true
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_constant_override("icon_max_width", icon_side)
	button.add_theme_constant_override("h_separation", UiTokens.MODAL_BUTTON_ICON_GAP)
	button.add_theme_color_override("font_color", UiTokens.NAVY)
	button.add_theme_constant_override("outline_size", 0)
	return button


## The plate a modal button is drawn on: "home_play" (gold) or "button_back" (cream).
static func plate_of(button: Button) -> String:
	return str(button.get_meta("plate", ""))


## The painted, outlined star of the toast and coin sparkles (SOU-264, Board 2026-12-24:
## `sparkle.png` hardly showed on the cream panels). 128 px, mipmaps on.
const SPARKLE_STAR_ART: Texture2D = preload("res://assets/skins/fx/fx_sparkle_burst/sparkle_star.png")


## A spray of `sparkle_star.png` sprites (phase4-effects.md 10.1 and 10.2, SOU-264): one per
## entry of `angles` (radians, Godot's: -PI / 2 is straight up) leaves `centre` (in
## `layer`'s coordinates) at `start` px from it, travels `reach` px further with an ease
## out over `seconds`, keeps its tint's alpha for the first `hold` share of the time and
## then fades to 0, its box going from `box_from` to `box_to` px (with `twinkles` > 0 it
## swings between the two that many times instead, starting at `box_to`). Sprite `i` takes
## `tints[i % tints.size()]`. The spray is one touch-ignoring Control tagged "sparkle_burst"
## (so UiMotion.live_sparkles counts it and UiMotion.free_sparkles frees it, with a screen's
## close) and `tag`; it frees itself at the end. Its tween is the meta "tween" (a test
## pauses it and drives it with `custom_step`). With `follow`, the centre is that control's
## centre, read again whenever it or the spray moves (a coin icon in a row that re-centres
## as "+N" widens; a spray laid out by a container), so the sparkles keep their place.
## `layer` may be a container: the sprites are placed in the spray's own coordinates.
static func sparkle_spray(layer: Control, centre: Vector2, angles: Array[float], reach: float, seconds: float,
		box_from: float, box_to: float, tints: Array[Color], twinkles: float, tag: StringName, follow: Control = null,
		hold: float = 0.0, start: float = 0.0) -> Control:
	var spray: Spray = Spray.new()
	spray.name = "SparkleSpray"
	spray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spray.set_meta("sparkle_burst", true)
	spray.set_meta(tag, true)
	# Drawn at 24 to 40 px from 128: the star's mipmaps keep its outline smooth.
	spray.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spray.centre = centre
	spray.angles = angles
	spray.reach = reach
	spray.start = start
	spray.box_from = box_from
	spray.box_to = box_to
	spray.hold = hold
	spray.twinkles = twinkles
	spray.follow = follow
	layer.add_child(spray)
	for index: int in range(angles.size()):
		var piece: TextureRect = TextureRect.new()
		piece.name = "Sparkle%d" % index
		piece.texture = SPARKLE_STAR_ART
		piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.modulate = tints[index % tints.size()] if not tints.is_empty() else Color.WHITE
		spray.add_child(piece)
		spray.pieces.append(piece)
		spray.alphas.append(piece.modulate.a)
	if follow != null:
		# Bound to the spray: the connection goes when the spray is freed.
		follow.item_rect_changed.connect(spray.place)
	spray.item_rect_changed.connect(spray.place)
	spray.step(0.0)
	var tween: Tween = spray.create_tween()
	tween.tween_method(spray.step, 0.0, 1.0, seconds)
	tween.tween_callback(spray.queue_free)
	spray.set_meta("tween", tween)
	return spray


## One spray of `sparkle_spray`: its sprites placed as a pure function of its progress.
class Spray:
	extends Control
	var pieces: Array[TextureRect] = []
	var angles: Array[float] = []
	var centre: Vector2 = Vector2.ZERO
	var reach: float = 0.0
	var start: float = 0.0
	var box_from: float = 0.0
	var box_to: float = 0.0
	var hold: float = 0.0
	## Each sprite's tint alpha (the alpha it holds).
	var alphas: Array[float] = []
	var twinkles: float = 0.0
	var follow: Control = null
	var progress: float = 0.0

	func step(value: float) -> void:
		progress = value
		place()

	func place() -> void:
		var side: float = ResultKit.spray_side(progress, box_from, box_to, twinkles)
		# The centre in this spray's coordinates (its parent may have moved it: a container).
		var origin: Vector2 = centre - position
		# (Not before `follow` is laid out: until then `centre` is the better guess.)
		if follow != null and is_instance_valid(follow) and follow.is_inside_tree() and is_inside_tree() and follow.size != Vector2.ZERO:
			origin = ResultKit.centre_in(self, follow)
		var share: float = ResultKit.spray_alpha(progress, hold)
		for index: int in range(pieces.size()):
			pieces[index].size = Vector2.ONE * side
			pieces[index].position = origin + ResultKit.spray_offset(angles[index], reach, progress, start) - Vector2.ONE * side * 0.5
			pieces[index].modulate.a = alphas[index] * share


## `control`'s centre in `layer`'s coordinates (a scale about its centre pivot leaves it).
static func centre_in(layer: Control, control: Control) -> Vector2:
	return layer.get_global_transform().affine_inverse() * (control.get_global_transform() * (control.size * 0.5))


## A spray sprite's offset from its centre at `progress` (0..1): `start` px along `angle`, then
## `reach` px further, eased out.
static func spray_offset(angle: float, reach: float, progress: float, start: float = 0.0) -> Vector2:
	var p: float = clampf(progress, 0.0, 1.0)
	return Vector2.from_angle(angle) * (start + reach * (1.0 - (1.0 - p) * (1.0 - p)))


## A spray sprite's alpha share at `progress`: 1 for the first `hold` share, then down to 0.
static func spray_alpha(progress: float, hold: float = 0.0) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	if p <= hold:
		return 1.0
	return 1.0 - (p - hold) / maxf(1.0 - hold, 0.0001)


## A spray sprite's box at `progress`: `box_from` to `box_to`, or a twinkle between them.
static func spray_side(progress: float, box_from: float, box_to: float, twinkles: float) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	if twinkles <= 0.0:
		return lerpf(box_from, box_to, p)
	return lerpf(box_from, box_to, 0.5 + 0.5 * cos(TAU * twinkles * p))


## The live sprays tagged `tag` under `root` (not yet freed).
static func sprays(root: Node, tag: StringName) -> Array[Control]:
	var found: Array[Control] = []
	for node: Node in root.find_children("*", "Control", true, false):
		if node.has_meta(tag) and not node.is_queued_for_deletion():
			found.append(node as Control)
	return found


## Frees every spray tagged `tag` under `root` at once.
static func free_sprays(root: Node, tag: StringName) -> void:
	for spray: Control in sprays(root, tag):
		spray.get_parent().remove_child(spray)
		spray.queue_free()


# --- Coin sparkles (phase4-effects.md 10.2, SOU-264) --------------------------------------

## Each step of the coin count-up: 2 GOLD stars leave the coin icon's edge
## (COIN_SPARKLE_START px from its centre) and travel COIN_SPARKLE_REACH px further in
## COIN_SPARKLE_S, their box COIN_SPARKLE_BOX_FROM to _TO px, at full alpha for the first
## COIN_SPARKLE_HOLD of the time, then fading. They are drawn behind the coin icon (and
## its row), and open over its top and its left side, away from "+N" (Board 2026-12-24,
## second review: at 0.45 s and 52 px up to 3 pairs lay over the coin in a clump).
## The reach is 18 px (Board, third review: at 30 px the top stars crossed the divider
## above the level results' coin row). A step sends its stars only when the newest live
## coin spray left at least COIN_SPARKLE_GAP_S of count time before (short counts step
## faster than that and the stars of close steps overlapped), and only when no live spray
## uses the same angles: with an 18 px path a new star overlaps a finished one on its own
## angle by about a quarter of a box. A spray takes the angle set the newest live spray did
## not use (even, odd, even ...). A row with a word left of the coin (the daily results'
## "Daily") sends COIN_SPARKLE_SINGLE: one star straight up, the left is not free.
const COIN_SPARKLE_TAG: StringName = &"coin_sparkles"
const COIN_SPARKLE_START: float = 34.0
const COIN_SPARKLE_REACH: float = 18.0
const COIN_SPARKLE_GAP_S: float = 0.15
const COIN_SPARKLE_SINGLE: Array[float] = [-90.0]
## The angle sets (meta "coin_set" of a spray).
const COIN_SET_EVEN: int = 0
const COIN_SET_ODD: int = 1
const COIN_SET_SINGLE: int = 2
const COIN_SPARKLE_S: float = 0.32
const COIN_SPARKLE_HOLD: float = 0.5
const COIN_SPARKLE_BOX_FROM: float = 26.0
const COIN_SPARKLE_BOX_TO: float = 20.0
## The two angles (degrees) of the even steps, then of the odd steps.
const COIN_SPARKLE_ANGLES_EVEN: Array[float] = [-65.0, -155.0]
const COIN_SPARKLE_ANGLES_ODD: Array[float] = [-110.0, 160.0]


## The angles (radians) of angle set `set_id` (COIN_SET_*).
static func coin_set_angles(set_id: int) -> Array[float]:
	var degrees: Array[float] = COIN_SPARKLE_ANGLES_EVEN
	if set_id == COIN_SET_ODD:
		degrees = COIN_SPARKLE_ANGLES_ODD
	elif set_id == COIN_SET_SINGLE:
		degrees = COIN_SPARKLE_SINGLE
	var out: Array[float] = []
	for value: float in degrees:
		out.append(deg_to_rad(value))
	return out


## The angles (radians) of the first spray of a count (even), or of the daily row's (single).
static func coin_sparkle_angles(index: int, single: bool = false) -> Array[float]:
	if single:
		return coin_set_angles(COIN_SET_SINGLE)
	return coin_set_angles(COIN_SET_EVEN if index % 2 == 0 else COIN_SET_ODD)


## The newest live coin spray under `screen` (the highest "coin_step"), or null.
static func newest_coin_spray(screen: Node) -> Control:
	var newest: Control = null
	for spray: Control in sprays(screen, COIN_SPARKLE_TAG):
		if newest == null or int(spray.get_meta("coin_step", -1)) > int(newest.get_meta("coin_step", -1)):
			newest = spray
	return newest


## The angle set step `index` would use on `screen`, or -1 when it sends nothing: the newest
## live spray left less than COIN_SPARKLE_GAP_S of count time before (`step_s` a step), or a
## live spray already uses that set.
static func coin_sparkle_set(screen: Node, index: int, step_s: float, single: bool) -> int:
	var newest: Control = newest_coin_spray(screen)
	# (A newest spray with a higher step is a leftover of an earlier count: no gap to keep.)
	var newest_step: int = int(newest.get_meta("coin_step", -1000)) if newest != null else -1000
	if newest_step <= index and float(index - newest_step) * step_s < COIN_SPARKLE_GAP_S - 0.0001:
		return -1
	var set_id: int = COIN_SET_SINGLE
	if not single:
		set_id = COIN_SET_EVEN
		if newest != null and int(newest.get_meta("coin_set", COIN_SET_ODD)) == COIN_SET_EVEN:
			set_id = COIN_SET_ODD
	for spray: Control in sprays(screen, COIN_SPARKLE_TAG):
		if int(spray.get_meta("coin_set", -1)) == set_id:
			return -1
	return set_id


## Step `index` of a count-up on `screen` (a step every `step_s` of count time): 2 GOLD stars
## from `icon`'s edge (1 straight up with `single`), drawn behind it (see `behind_layer`).
## None under `reduce_motion`, when `coin_sparkle_set` finds no free set, or when they would
## take the screen's live sparkles past UiTokens.SPARKLE_MAX_LIVE. Returns the spray or null.
static func coin_sparkles(screen: Control, icon: Control, index: int, reduce_motion: bool, step_s: float = COIN_SPARKLE_GAP_S,
		single: bool = false) -> Control:
	if reduce_motion or icon == null or not icon.is_inside_tree():
		return null
	var set_id: int = coin_sparkle_set(screen, index, step_s, single)
	if set_id < 0:
		return null
	var angles: Array[float] = coin_set_angles(set_id)
	if UiMotion.live_sparkles(screen) + angles.size() > UiTokens.SPARKLE_MAX_LIVE:
		return null
	var branch: Control = behind_layer(icon)
	var layer: Control = branch.get_parent() as Control
	if layer == null:
		return null
	# They follow the icon: the row re-centres as "+N" widens, so a fixed point would drift toward the number.
	var spray: Control = sparkle_spray(layer, centre_in(layer, icon), angles, COIN_SPARKLE_REACH, COIN_SPARKLE_S,
			COIN_SPARKLE_BOX_FROM, COIN_SPARKLE_BOX_TO, [UiTokens.GOLD] as Array[Color], 0.0, COIN_SPARKLE_TAG, icon,
			COIN_SPARKLE_HOLD, COIN_SPARKLE_START)
	spray.set_meta("coin_step", index)
	spray.set_meta("coin_set", set_id)
	layer.move_child(spray, branch.get_index())
	return spray


## The node a spray goes just before to draw behind `control`: `control`, or its nearest
## ancestor whose parent is not a Container (a container would lay the spray out among its
## children). The spray is added to that node's parent at that node's index.
static func behind_layer(control: Control) -> Control:
	var branch: Control = control
	while branch.get_parent() is Container:
		branch = branch.get_parent() as Control
	return branch


## The divider (2.1 item 5, 3.1 item 2): a 4 px navy line at 18 %.
static func make_divider(node_name: String) -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.name = node_name
	line.color = UiTokens.RESULT_DIVIDER_COLOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
