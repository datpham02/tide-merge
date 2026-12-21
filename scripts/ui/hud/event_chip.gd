class_name EventChip
extends Control
## A boon chip of the level HUD (m5-design.md 5.3 and 8.1; SOU-184): the Bloom
## chip (sparkle glyph and "×2") or the Slack chip (flat-wave glyph and "Calm"). A cream
## plate at most 96 px tall with a fixed width, the SOU-187 glyph and a 2.0 s
## ring round it that fills during the telegraph and drains over the 10.0 s
## effect; in the last 1.0 s the chip blinks at 2 Hz. It reads without colour
## by its glyph, its ring is never white, red, the timer's gold or the shark
## marker's magenta, and it never catches a touch.
##
## The HUD drives it with `show_state()` each frame from the game's
## `BloomEvent` / `SlackEvent` (pure state, so Pause freezes it).
##
## Phase 4 (phase4-screens.md 4.2 item 11): the plate is the `hud_chip` picture
## (nine-patch, cream at 68 %), a child drawn behind the ring, glyph and text.

const HEIGHT: float = 96.0
const PLATE_ART: Texture2D = preload("res://assets/ui/art/phase4/hud_chip.png")
## Each chip's fixed width: the Bloom chip holds "×2", the Slack chip the word
## "Calm" (Board 2026-12-09). Side by side with a 10 px gap from x 24 they end
## at x 386, left of the waiting piece's timer ring (x 390 at its widest).
const BLOOM_WIDTH: float = 152.0
const SLACK_WIDTH: float = 200.0
const RING_WIDTH: float = 7.0
## With a text the ring sits this much left of the round end's centre and shrinks
## just enough to stay 16 px clear of the text.
const RING_SHIFT: float = 4.0
const GLYPH_INSET: float = 12.0
const BLINK_HZ: float = 2.0
const BLINK_DIM: float = 0.35
## Room kept on the right of the text, and the smallest text size allowed.
const TEXT_PAD: float = 14.0
const TEXT_MIN_FONT: int = 30
## The text beside the Bloom glyph (the art carries none, style sheet 23.2).
const BLOOM_TEXT: String = "×2"
## The calm label beside the Slack glyph (Board 2026-12-09).
const SLACK_TEXT: String = "Calm"

var glyph: Texture2D = null
var text: String = ""
var ring_color: Color = UiTokens.OCEAN_BLUE
var chip_width: float = BLOOM_WIDTH
## Reduce Motion: no blink (the chip and its text stay steady).
var reduce_motion: bool = false
## 0 to 1: the ring's sweep now.
var fraction: float = 0.0

var _plate: NinePatchRect = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(chip_width, HEIGHT)
	size = Vector2(chip_width, HEIGHT)
	_plate = NinePatchRect.new()
	_plate.name = "Plate"
	_plate.texture = PLATE_ART
	_plate.patch_margin_left = int(UiTokens.HUD_CHIP_MARGINS.x)
	_plate.patch_margin_top = int(UiTokens.HUD_CHIP_MARGINS.y)
	_plate.patch_margin_right = int(UiTokens.HUD_CHIP_MARGINS.z)
	_plate.patch_margin_bottom = int(UiTokens.HUD_CHIP_MARGINS.w)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.show_behind_parent = true
	_plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_plate)
	visible = false


## The plate under the ring and the glyph (tests).
func plate() -> NinePatchRect:
	return _plate


## The text's font size: the largest up to FONT_CAPTION that fits beside the glyph.
func text_font_size() -> int:
	var font: Font = get_theme_default_font()
	var room: float = chip_width - HEIGHT - TEXT_PAD
	var font_size: int = UiTokens.FONT_CAPTION
	while font_size > TEXT_MIN_FONT and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > room:
		font_size -= 2
	return font_size


## True when the text fits beside the glyph inside the plate (tests, QA).
func text_fits() -> bool:
	var font: Font = get_theme_default_font()
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, text_font_size()).x <= chip_width - HEIGHT - TEXT_PAD + 0.5


## Shows the chip for a telegraph (`warning` true: the ring fills over
## `warn_s`) or an effect (the ring drains over `duration_s`, blinking in the
## last `end_warn_s`); hides it when `phase_on` is false.
func show_state(phase_on: bool, warning: bool, left: float, warn_s: float, duration_s: float, end_warn_s: float) -> void:
	visible = phase_on
	if not phase_on:
		return
	var blink: bool = false
	if warning:
		fraction = clampf(1.0 - left / maxf(warn_s, 0.001), 0.0, 1.0)
	else:
		fraction = clampf(left / maxf(duration_s, 0.001), 0.0, 1.0)
		# Blinks on the effect's own clock, so Pause freezes it too.
		blink = not reduce_motion and left <= end_warn_s and fposmod(left * BLINK_HZ, 1.0) < 0.5
	modulate.a = BLINK_DIM if blink else 1.0
	queue_redraw()


func is_blinking() -> bool:
	return visible and modulate.a < 1.0


## The ring's centre: left in the chip when it has a text, else the middle.
func ring_centre() -> Vector2:
	if text.is_empty():
		return size * 0.5
	return Vector2(HEIGHT * 0.5 - RING_SHIFT, HEIGHT * 0.5)


## The ring's radius: as before, but with a text it ends 16 px before the text's
## room (Board, SOU-245 review: a number and an icon beside it are 16 px apart).
func ring_radius() -> float:
	var radius: float = HEIGHT * 0.5 - UiTokens.BORDER_THIN - RING_WIDTH * 0.5 - 2.0
	if text.is_empty():
		return radius
	return minf(radius, HEIGHT - float(UiTokens.HUD_NUMBER_ICON_GAP) - ring_centre().x - RING_WIDTH * 0.5)


## The ring's right edge and the text's left edge, in the chip (tests).
func ring_right() -> float:
	return ring_centre().x + ring_radius() + RING_WIDTH * 0.5


func text_left() -> float:
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, text_font_size())
	return HEIGHT + (size.x - HEIGHT - TEXT_PAD - text_size.x) * 0.5


func _draw() -> void:
	var centre: Vector2 = ring_centre()
	var radius: float = ring_radius()
	draw_arc(centre, radius, 0.0, TAU, 48, Color(UiTokens.NAVY, 0.18), RING_WIDTH, true)
	if fraction > 0.0:
		draw_arc(centre, radius, -PI * 0.5, -PI * 0.5 + TAU * fraction, 48, ring_color, RING_WIDTH, true)
	if glyph != null:
		var side: float = (radius - RING_WIDTH * 0.5) * 2.0 - GLYPH_INSET * 0.5
		draw_texture_rect(glyph, Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side)), false)
	if not text.is_empty():
		var font: Font = get_theme_default_font()
		var font_size: int = text_font_size()
		var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		var left: float = HEIGHT + (size.x - HEIGHT - TEXT_PAD - text_size.x) * 0.5
		var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(left, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, UiTokens.NAVY)
