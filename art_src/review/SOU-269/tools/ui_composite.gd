extends RefCounted
## SOU-269 review renderer: a CPU composite of a live Control tree, for headless runs where the
## engine cannot draw. Plates (StyleBoxTexture / StyleBoxFlat), TextureRects, NinePatchRects,
## TextureButtons, ColorRects and Sprite2Ds are copied from their real art at their real global
## rectangles; Label and Button text is laid out by the TextServer with the control's own font,
## size, colours and outline, and every glyph is copied from the engine's own FreeType glyph
## atlas. Controls that draw themselves in `_draw` (gloss, rings, decor, the pool) are left out.
## Each text drawn is also measured: its ink rectangle, the box it is centred in and the
## nearest plate under it, so a test can report clipped, touching or off-centre words.

var image: Image
var texts: Array[Dictionary] = []
var _ts: TextServer = TextServerManager.get_primary_interface()
var _images: Dictionary = {}
var _skip_draw_scripts: Array[String] = []
var _cap_cache: Dictionary = {}


func _init(size: Vector2i, background: Color) -> void:
	image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(background)


## Draws `root` and every visible descendant, CanvasLayers sorted by layer.
func draw_tree(root: Node) -> void:
	var layers: Array = []
	_collect_layers(root, 0, layers)
	layers.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for entry: Array in layers:
		for child: Node in (entry[1] as Node).get_children():
			_walk(child, Color.WHITE, Rect2(Vector2.ZERO, Vector2(image.get_size())), entry[1] != root or true)


func _collect_layers(node: Node, layer: int, out: Array) -> void:
	if node is CanvasLayer:
		if not (node as CanvasLayer).visible:
			return
		out.append([(node as CanvasLayer).layer, node])
	elif out.is_empty():
		out.append([layer, node])
	for child: Node in node.get_children():
		if child is CanvasLayer:
			_collect_layers(child, layer, out)
		elif not (child is CanvasItem):
			_collect_layers(child, layer, out)


func _walk(node: Node, parent_mod: Color, clip: Rect2, _top: bool) -> void:
	if node is CanvasLayer:
		return
	if not (node is CanvasItem):
		for child: Node in node.get_children():
			_walk(child, parent_mod, clip, false)
		return
	var item: CanvasItem = node as CanvasItem
	if not item.visible:
		return
	var mod: Color = parent_mod * item.modulate
	if mod.a <= 0.01:
		return
	var self_mod: Color = mod * item.self_modulate
	var child_clip: Rect2 = clip
	if item is Control:
		var control: Control = item as Control
		var rect: Rect2 = _global_rect(control)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			pass
		else:
			_draw_control(control, rect, self_mod, clip)
		if control.clip_contents or control is ScrollContainer:
			child_clip = clip.intersection(rect)
	elif item is Sprite2D:
		_draw_sprite(item as Sprite2D, self_mod, clip)
	for child: Node in node.get_children():
		_walk(child, mod, child_clip, false)


func _global_rect(control: Control) -> Rect2:
	var xf: Transform2D = control.get_global_transform_with_canvas()
	var scale: Vector2 = xf.get_scale()
	return Rect2(xf.origin, control.size * scale)


func _scale_of(item: CanvasItem) -> float:
	return item.get_global_transform_with_canvas().get_scale().y


# --- Controls -------------------------------------------------------------------------------------

func _draw_control(control: Control, rect: Rect2, mod: Color, clip: Rect2) -> void:
	if control is Label:
		_draw_label(control as Label, rect, mod, clip)
		return
	if control is ColorRect:
		_fill_rect(rect, (control as ColorRect).color * mod, clip)
		return
	if control is NinePatchRect:
		var nine: NinePatchRect = control as NinePatchRect
		if nine.texture != null:
			var margins: Vector4 = Vector4(nine.patch_margin_left, nine.patch_margin_top, nine.patch_margin_right, nine.patch_margin_bottom)
			_nine_patch(_tex_image(nine.texture, nine.region_rect), rect, margins, Vector4.ZERO, _scale_of(nine), mod, nine.draw_center, clip)
		return
	if control is TextureRect:
		_draw_texture_rect(control as TextureRect, rect, mod, clip)
		return
	if control is TextureButton:
		var tb: TextureButton = control as TextureButton
		var texture: Texture2D = tb.texture_normal
		if tb.disabled and tb.texture_disabled != null:
			texture = tb.texture_disabled
		if texture != null:
			_blit_scaled(_tex_image(texture, Rect2()), rect, mod, clip)
		return
	if control is Button:
		_draw_button(control as Button, rect, mod, clip)
		return
	if control is PanelContainer or control is Panel:
		var box: StyleBox = control.get_theme_stylebox("panel")
		_draw_stylebox(box, rect, _scale_of(control), mod, clip)
		return


func _draw_texture_rect(tr: TextureRect, rect: Rect2, mod: Color, clip: Rect2) -> void:
	if tr.texture == null:
		return
	var src: Image = _tex_image(tr.texture, Rect2())
	if src == null:
		return
	if tr.flip_h or tr.flip_v:
		src = src.duplicate() as Image
		if tr.flip_h:
			src.flip_x()
		if tr.flip_v:
			src.flip_y()
	var tex_size: Vector2 = Vector2(src.get_size())
	var scale: float = _scale_of(tr)
	var target: Rect2 = rect
	match tr.stretch_mode:
		TextureRect.STRETCH_KEEP, TextureRect.STRETCH_KEEP_CENTERED:
			var s: Vector2 = tr.texture.get_size() * scale
			target = Rect2(rect.position + (rect.size - s) * 0.5 if tr.stretch_mode == TextureRect.STRETCH_KEEP_CENTERED else rect.position, s)
		TextureRect.STRETCH_KEEP_ASPECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			var k: float = minf(rect.size.x / tex_size.x, rect.size.y / tex_size.y)
			var s2: Vector2 = tex_size * k
			target = Rect2(rect.position + ((rect.size - s2) * 0.5 if tr.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED else Vector2.ZERO), s2)
		TextureRect.STRETCH_KEEP_ASPECT_COVERED:
			var k2: float = maxf(rect.size.x / tex_size.x, rect.size.y / tex_size.y)
			var s3: Vector2 = tex_size * k2
			target = Rect2(rect.position + (rect.size - s3) * 0.5, s3)
			clip = clip.intersection(rect)
		_:
			target = rect
	_blit_scaled(src, target, mod, clip)


func _draw_button(button: Button, rect: Rect2, mod: Color, clip: Rect2) -> void:
	var state: String = "normal"
	if button.disabled:
		state = "disabled"
	elif button.toggle_mode and button.button_pressed:
		state = "pressed"
	var box: StyleBox = button.get_theme_stylebox(state)
	var scale: float = _scale_of(button)
	_draw_stylebox(box, rect, scale, mod, clip)
	var content: Rect2 = rect
	if box != null:
		content = Rect2(rect.position + Vector2(box.get_margin(SIDE_LEFT), box.get_margin(SIDE_TOP)) * scale,
				rect.size - Vector2(box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT), box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)) * scale)
	var icon_w: float = 0.0
	if button.icon != null:
		var icon_img: Image = _tex_image(button.icon, Rect2())
		var isz: Vector2 = button.icon.get_size() * scale
		var max_w: int = button.get_theme_constant("icon_max_width")
		if max_w > 0 and isz.x > max_w * scale:
			isz *= (max_w * scale) / isz.x
		if button.expand_icon:
			var k: float = minf(content.size.y / isz.y, 1e9)
			isz *= k
		icon_w = isz.x + button.get_theme_constant("h_separation") * scale
		if button.text == "":
			_blit_scaled(icon_img, Rect2(content.position + (content.size - isz) * 0.5, isz), mod, clip)
			return
		_blit_scaled(icon_img, Rect2(Vector2(content.position.x, content.position.y + (content.size.y - isz.y) * 0.5), isz), mod, clip)
	if button.text == "":
		return
	var colour_name: String = "font_disabled_color" if button.disabled else ("font_pressed_color" if state == "pressed" else "font_color")
	var text_rect: Rect2 = Rect2(content.position + Vector2(icon_w, 0.0), content.size - Vector2(icon_w, 0.0))
	_draw_text(button, button.text, text_rect, button.alignment, VERTICAL_ALIGNMENT_CENTER, TextServer.AUTOWRAP_OFF,
			button.get_theme_color(colour_name), mod, clip, scale, rect)


func _draw_label(label: Label, rect: Rect2, mod: Color, clip: Rect2) -> void:
	var text: String = label.text
	if label.uppercase:
		text = text.to_upper()
	if text == "" or label.visible_ratio <= 0.0:
		return
	if label.clip_text:
		clip = clip.intersection(rect)
	_draw_text(label, text, rect, label.horizontal_alignment, label.vertical_alignment, label.autowrap_mode,
			label.get_theme_color("font_color"), mod, clip, _scale_of(label), rect)


## Lays out `text` as the control does and draws it; records its measures in `texts`.
func _draw_text(control: Control, text: String, box: Rect2, h_align: int, v_align: int, autowrap: int,
		colour: Color, mod: Color, clip: Rect2, scale: float, own_rect: Rect2) -> void:
	var font: Font = control.get_theme_font("font")
	var font_size: int = control.get_theme_font_size("font_size")
	var outline: int = control.get_theme_constant("outline_size")
	var outline_colour: Color = control.get_theme_color("font_outline_color")
	var line_spacing: float = float(control.get_theme_constant("line_spacing")) if control is Label else 0.0
	var para: TextParagraph = TextParagraph.new()
	para.add_string(text, font, font_size)
	para.alignment = h_align as HorizontalAlignment
	if autowrap != TextServer.AUTOWRAP_OFF:
		para.width = box.size.x / scale
		var flags: int = TextServer.BREAK_MANDATORY
		match autowrap:
			TextServer.AUTOWRAP_ARBITRARY:
				flags |= TextServer.BREAK_GRAPHEME_BOUND
			TextServer.AUTOWRAP_WORD:
				flags |= TextServer.BREAK_WORD_BOUND
			TextServer.AUTOWRAP_WORD_SMART:
				flags |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		para.break_flags = flags
	var lines: int = para.get_line_count()
	var total_h: float = 0.0
	for i: int in lines:
		total_h += para.get_line_size(i).y + (line_spacing if i > 0 else 0.0)
	var y: float = 0.0
	match v_align:
		VERTICAL_ALIGNMENT_CENTER:
			y = (box.size.y / scale - total_h) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			y = box.size.y / scale - total_h
		_:
			y = 0.0
	var ink: Rect2 = Rect2()
	var have_ink: bool = false
	var first_baseline: float = 0.0
	var first_drop: float = 0.0
	var cap: float = _cap_height(font, font_size)
	for i: int in lines:
		var line_size: Vector2 = para.get_line_size(i)
		var ascent: float = para.get_line_ascent(i)
		var x: float = 0.0
		var avail: float = box.size.x / scale
		match h_align:
			HORIZONTAL_ALIGNMENT_CENTER:
				x = (avail - line_size.x) * 0.5
			HORIZONTAL_ALIGNMENT_RIGHT:
				x = avail - line_size.x
		if i > 0:
			y += line_spacing
		var baseline: float = y + ascent
		if i == 0:
			first_baseline = baseline
		var origin: Vector2 = box.position + Vector2(x, baseline) * scale
		var glyphs: Array = _ts.shaped_text_get_glyphs(para.get_line_rid(i))
		if i == 0 and not glyphs.is_empty():
			first_drop = ((glyphs[0] as Dictionary).get("offset", Vector2.ZERO) as Vector2).y
		for pass_outline: bool in [true, false]:
			if pass_outline and (outline <= 0 or outline_colour.a <= 0.0):
				continue
			var pen: float = 0.0
			for g: Dictionary in glyphs:
				var rid: RID = g.get("font_rid", RID())
				var index: int = int(g.get("index", 0))
				var gsize: int = int(g.get("font_size", font_size))
				var offset: Vector2 = g.get("offset", Vector2.ZERO)
				var repeat: int = int(g.get("repeat", 1))
				for _r: int in repeat:
					if rid.is_valid() and index != 0:
						var r: Rect2 = _draw_glyph(rid, gsize, outline if pass_outline else 0, index,
								origin + (Vector2(pen, 0.0) + offset) * scale, scale,
								(outline_colour if pass_outline else colour) * mod, clip)
						if r.size.x > 0.0 and not pass_outline:
							ink = r if not have_ink else ink.merge(r)
							have_ink = true
					pen += float(g.get("advance", 0.0))
		y += line_size.y
	if have_ink:
		var baseline_px: float = box.position.y + (first_baseline + first_drop) * scale
		texts.append({
			"node": control, "path": str(control.get_path()), "text": text, "font_size": font_size, "lines": lines,
			"box": box, "own": own_rect, "ink": ink, "outline": outline * scale,
			"cap_centre": baseline_px - cap * scale * 0.5, "box_centre": box.position.y + box.size.y * 0.5,
			"single_centered": lines == 1 and v_align == VERTICAL_ALIGNMENT_CENTER,
		})


## The font's cap height ("H" ink) at `font_size`.
func _cap_height(font: Font, font_size: int) -> float:
	var key: String = "%d:%d" % [font.get_instance_id(), font_size]
	if _cap_cache.has(key):
		return _cap_cache[key]
	var rid: RID = font.get_rids()[0]
	var idx: int = _ts.font_get_glyph_index(rid, font_size, "H".unicode_at(0), 0)
	var d: Dictionary = _ts.font_get_glyph_contours(rid, font_size, idx)
	var lo: float = 0.0
	for p: Vector3 in d.get("points", PackedVector3Array()):
		lo = minf(lo, p.y)
	_cap_cache[key] = -lo
	return -lo


func _draw_glyph(rid: RID, font_size: int, outline: int, index: int, pen: Vector2, scale: float, colour: Color, clip: Rect2) -> Rect2:
	var key: Vector2i = Vector2i(font_size, outline)
	var tex_idx: int = _ts.font_get_glyph_texture_idx(rid, key, index)
	if tex_idx < 0:
		return Rect2()
	var uv: Rect2 = _ts.font_get_glyph_uv_rect(rid, key, index)
	var goff: Vector2 = _ts.font_get_glyph_offset(rid, key, index)
	var gsize: Vector2 = _ts.font_get_glyph_size(rid, key, index)
	if uv.size.x <= 0.0 or uv.size.y <= 0.0:
		return Rect2()
	var atlas: Image = _ts.font_get_texture_image(rid, key, tex_idx)
	if atlas == null:
		return Rect2()
	var region: Image = atlas.get_region(Rect2i(uv.position.round(), uv.size.round()))
	if region.is_compressed():
		region.decompress()
	region.convert(Image.FORMAT_RGBA8)
	var dst: Rect2 = Rect2(pen + goff * scale, gsize * scale)
	if not is_equal_approx(scale, 1.0) or Vector2i(dst.size.round()) != region.get_size():
		var w: int = maxi(1, roundi(dst.size.x))
		var h: int = maxi(1, roundi(dst.size.y))
		region.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var drawn: Rect2 = Rect2()
	var x0: int = roundi(dst.position.x)
	var y0: int = roundi(dst.position.y)
	var lo: Vector2i = Vector2i(region.get_width(), region.get_height())
	var hi: Vector2i = Vector2i(-1, -1)
	for yy: int in region.get_height():
		var py: int = y0 + yy
		if py < clip.position.y or py >= clip.end.y or py < 0 or py >= image.get_height():
			continue
		for xx: int in region.get_width():
			var px: int = x0 + xx
			if px < clip.position.x or px >= clip.end.x or px < 0 or px >= image.get_width():
				continue
			var a: float = region.get_pixel(xx, yy).a * colour.a
			if a <= 0.0:
				continue
			var under: Color = image.get_pixel(px, py)
			image.set_pixel(px, py, under.blend(Color(colour.r, colour.g, colour.b, a)))
			if a > 0.25:
				lo = Vector2i(mini(lo.x, xx), mini(lo.y, yy))
				hi = Vector2i(maxi(hi.x, xx), maxi(hi.y, yy))
	if hi.x >= lo.x:
		drawn = Rect2(Vector2(x0 + lo.x, y0 + lo.y), Vector2(hi.x - lo.x + 1, hi.y - lo.y + 1))
	return drawn


# --- Plates and pictures --------------------------------------------------------------------------

func _draw_stylebox(box: StyleBox, rect: Rect2, scale: float, mod: Color, clip: Rect2) -> void:
	if box == null:
		return
	if box is StyleBoxTexture:
		var t: StyleBoxTexture = box as StyleBoxTexture
		if t.texture == null:
			return
		var margins: Vector4 = Vector4(t.texture_margin_left, t.texture_margin_top, t.texture_margin_right, t.texture_margin_bottom)
		var expand: Vector4 = Vector4(t.expand_margin_left, t.expand_margin_top, t.expand_margin_right, t.expand_margin_bottom)
		_nine_patch(_tex_image(t.texture, t.region_rect), rect, margins, expand, scale, mod * t.modulate_color, t.draw_center, clip)
	elif box is StyleBoxFlat:
		_draw_flat(box as StyleBoxFlat, rect, scale, mod, clip)


func _draw_flat(f: StyleBoxFlat, rect: Rect2, scale: float, mod: Color, clip: Rect2) -> void:
	var r: Rect2 = rect.grow_individual(f.expand_margin_left * scale, f.expand_margin_top * scale, f.expand_margin_right * scale, f.expand_margin_bottom * scale)
	var w: int = maxi(1, ceili(r.size.x))
	var h: int = maxi(1, ceili(r.size.y))
	var radius: float = minf(float(f.corner_radius_top_left) * scale, minf(r.size.x, r.size.y) * 0.5)
	var bw: float = float(f.border_width_top) * scale
	var svg: String = "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>" % [w, h + 16]
	if f.shadow_color.a > 0.0 and f.shadow_size > 0:
		svg += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='#%s' fill-opacity='%f'/>" % [
			f.shadow_offset.x * scale, f.shadow_offset.y * scale, r.size.x, r.size.y, radius, f.shadow_color.to_html(false), f.shadow_color.a]
	var fill: String = "fill='#%s' fill-opacity='%f'" % [f.bg_color.to_html(false), f.bg_color.a] if f.draw_center else "fill='none'"
	if bw > 0.0:
		svg += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' %s stroke='#%s' stroke-opacity='%f' stroke-width='%f'/>" % [
			bw * 0.5, bw * 0.5, r.size.x - bw, r.size.y - bw, maxf(0.0, radius - bw * 0.5), fill, f.border_color.to_html(false), f.border_color.a, bw]
	else:
		svg += "<rect x='0' y='0' width='%f' height='%f' rx='%f' %s/>" % [r.size.x, r.size.y, radius, fill]
	svg += "</svg>"
	var img: Image = Image.new()
	if img.load_svg_from_string(svg) != OK:
		return
	img.convert(Image.FORMAT_RGBA8)
	_blit(img, Vector2i(r.position.round()), mod, clip)


func _nine_patch(src: Image, rect: Rect2, margins: Vector4, expand: Vector4, scale: float, mod: Color, draw_center: bool, clip: Rect2) -> void:
	if src == null:
		return
	var r: Rect2 = rect.grow_individual(expand.x * scale, expand.y * scale, expand.z * scale, expand.w * scale)
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var ml: int = int(margins.x)
	var mt: int = int(margins.y)
	var mr: int = int(margins.z)
	var mb: int = int(margins.w)
	var dl: float = margins.x * scale
	var dt: float = margins.y * scale
	var dr: float = margins.z * scale
	var db: float = margins.w * scale
	# Shrink the corners when the target is smaller than the margins (as the engine does).
	if dl + dr > r.size.x and dl + dr > 0.0:
		var k: float = r.size.x / (dl + dr)
		dl *= k
		dr *= k
	if dt + db > r.size.y and dt + db > 0.0:
		var k2: float = r.size.y / (dt + db)
		dt *= k2
		db *= k2
	var xs_src: Array[int] = [0, ml, sw - mr, sw]
	var ys_src: Array[int] = [0, mt, sh - mb, sh]
	var xs_dst: Array[float] = [r.position.x, r.position.x + dl, r.end.x - dr, r.end.x]
	var ys_dst: Array[float] = [r.position.y, r.position.y + dt, r.end.y - db, r.end.y]
	for j: int in 3:
		for i: int in 3:
			if i == 1 and j == 1 and not draw_center:
				continue
			var sx: int = xs_src[i]
			var sy: int = ys_src[j]
			var sww: int = xs_src[i + 1] - sx
			var shh: int = ys_src[j + 1] - sy
			if sww <= 0 or shh <= 0:
				continue
			var x0: int = roundi(xs_dst[i])
			var y0: int = roundi(ys_dst[j])
			var w: int = roundi(xs_dst[i + 1]) - x0
			var h: int = roundi(ys_dst[j + 1]) - y0
			if w <= 0 or h <= 0:
				continue
			var part: Image = src.get_region(Rect2i(sx, sy, sww, shh))
			part.resize(w, h, Image.INTERPOLATE_BILINEAR)
			_blit(part, Vector2i(x0, y0), mod, clip)


func _draw_sprite(sprite: Sprite2D, mod: Color, clip: Rect2) -> void:
	if sprite.texture == null:
		return
	var src: Image = _tex_image(sprite.texture, sprite.region_rect if sprite.region_enabled else Rect2())
	if src == null:
		return
	var xf: Transform2D = sprite.get_global_transform_with_canvas()
	var s: Vector2 = xf.get_scale()
	var size: Vector2 = Vector2(src.get_size()) * s
	var pos: Vector2 = xf.origin + sprite.offset * s
	if sprite.centered:
		pos -= size * 0.5
	_blit_scaled(src, Rect2(pos, size), mod, clip)


func _tex_image(texture: Texture2D, region: Rect2) -> Image:
	if texture == null:
		return null
	var key: String = "%d:%s" % [texture.get_instance_id(), region]
	if _images.has(key):
		return _images[key]
	var img: Image = null
	if texture is AtlasTexture:
		var at: AtlasTexture = texture as AtlasTexture
		var base: Image = _tex_image(at.atlas, Rect2())
		if base != null:
			img = base.get_region(Rect2i(at.region))
	else:
		img = texture.get_image()
	if img == null:
		_images[key] = null
		return null
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if region.size.x > 0.0 and region.size.y > 0.0:
		img = img.get_region(Rect2i(region))
	_images[key] = img
	return img


func _blit_scaled(src: Image, target: Rect2, mod: Color, clip: Rect2) -> void:
	if src == null:
		return
	var w: int = roundi(target.size.x)
	var h: int = roundi(target.size.y)
	if w <= 0 or h <= 0:
		return
	var img: Image = src
	if img.get_width() != w or img.get_height() != h:
		img = src.duplicate() as Image
		img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	_blit(img, Vector2i(target.position.round()), mod, clip)


## Alpha-blends `src` at `pos`, tinted by `mod`, inside `clip`.
func _blit(src: Image, pos: Vector2i, mod: Color, clip: Rect2) -> void:
	var area: Rect2i = Rect2i(pos, src.get_size()).intersection(Rect2i(clip.position.round(), clip.size.round())).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if area.size.x <= 0 or area.size.y <= 0:
		return
	var part: Image = src.get_region(Rect2i(area.position - pos, area.size))
	if not mod.is_equal_approx(Color.WHITE):
		part = _tinted(part, mod)
	image.blend_rect(part, Rect2i(Vector2i.ZERO, area.size), area.position)


func _tinted(src: Image, mod: Color) -> Image:
	var out: Image = src.duplicate() as Image
	if out.get_width() * out.get_height() > 700000:
		return out
	for y: int in out.get_height():
		for x: int in out.get_width():
			var c: Color = out.get_pixel(x, y)
			if c.a > 0.0:
				out.set_pixel(x, y, c * mod)
	return out


func _fill_rect(rect: Rect2, colour: Color, clip: Rect2) -> void:
	if colour.a <= 0.0:
		return
	var area: Rect2i = Rect2i(rect.position.round(), rect.size.round()).intersection(Rect2i(clip.position.round(), clip.size.round())).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	if area.size.x <= 0 or area.size.y <= 0:
		return
	var part: Image = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	part.fill(colour)
	image.blend_rect(part, Rect2i(Vector2i.ZERO, area.size), area.position)


# --- Text report ----------------------------------------------------------------------------------

## The nearest ancestor (or the control itself) drawn as a plate: a Button / Panel stylebox with a
## texture or a fill, a NinePatchRect or a TextureRect sibling under the text's box.
static func plate_of(control: Control) -> Control:
	var node: Node = control
	while node != null and node is Control:
		var c: Control = node as Control
		if c is NinePatchRect:
			return c
		if c is Button or c is PanelContainer or c is Panel:
			var box: StyleBox = c.get_theme_stylebox("normal" if c is Button else "panel")
			if box is StyleBoxTexture and (box as StyleBoxTexture).texture != null:
				return c
			if box is StyleBoxFlat and (box as StyleBoxFlat).draw_center and (box as StyleBoxFlat).bg_color.a > 0.2:
				return c
		node = node.get_parent()
	return null


## One line per text: ink, box, centring and room, with flags. Returns the lines.
func report(tag: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(image.get_size()))
	for i: int in texts.size():
		var t: Dictionary = texts[i]
		var ink: Rect2 = t["ink"]
		var own: Rect2 = t["own"]
		var flags: PackedStringArray = []
		var plate: Control = plate_of(t["node"] as Control)
		var plate_rect: Rect2 = _global_rect(plate) if plate != null else Rect2()
		if plate != null:
			var gap_l: float = ink.position.x - plate_rect.position.x
			var gap_r: float = plate_rect.end.x - ink.end.x
			if gap_l < 0.0 or gap_r < 0.0:
				flags.append("OUT_OF_PLATE(%.0f,%.0f)" % [gap_l, gap_r])
		if not screen.encloses(ink):
			flags.append("OFF_SCREEN")
		for j: int in texts.size():
			if j <= i or _screen_of(str(texts[j]["path"])) != _screen_of(str(t["path"])):
				continue
			var other: Rect2 = texts[j]["ink"]
			if ink.intersects(other):
				var common: Rect2 = ink.intersection(other)
				if common.get_area() > 4.0:
					flags.append("OVERLAPS[%s]" % texts[j]["text"])
		var dy: float = float(t["cap_centre"]) - float(t["box_centre"])
		out.append("%s | %s | '%s' size %d lines %d | box %s ink %s | cap_centre-box_centre %.1f%s | plate %s | %s" % [
			tag, t["path"], str(t["text"]).replace("\n", "\\n"), t["font_size"], t["lines"], _r(t["box"]), _r(ink), dy,
			"" if t["single_centered"] else " (n/a)", _r(plate_rect) if plate != null else "-", " ".join(flags)])
	return out


## The screen a text belongs to: the first three parts of its path (/root/Ui/MainMenu).
static func _screen_of(path: String) -> String:
	var parts: PackedStringArray = path.split("/", false)
	return "/".join(parts.slice(0, mini(3, parts.size())))


static func _r(r: Rect2) -> String:
	return "(%d,%d %dx%d)" % [roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)]
