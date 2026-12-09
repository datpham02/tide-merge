class_name EventChip
extends Control
## A boon chip of the level HUD (m5-design.md 5.3 and 8.1; SOU-184): the Bloom
## chip (sparkle glyph and "×2") or the Slack chip (flat-wave glyph). A cream
## plate at most 96 px tall with a fixed width, the SOU-187 glyph and a 2.0 s
## ring round it that fills during the telegraph and drains over the 10.0 s
## effect; in the last 1.0 s the chip blinks at 2 Hz. It reads without colour
## by its glyph, its ring is never white, red, the timer's gold or the shark
## marker's magenta, and it never catches a touch.
##
## The HUD drives it with `show_state()` each frame from the game's
## `BloomEvent` / `SlackEvent` (pure state, so Pause freezes it).

const HEIGHT: float = 96.0
const WIDTH: float = 168.0
const RING_WIDTH: float = 7.0
const GLYPH_INSET: float = 12.0
const BLINK_HZ: float = 2.0
const BLINK_DIM: float = 0.35
## The text beside the Bloom glyph (the art carries none, style sheet 23.2).
const BLOOM_TEXT: String = "×2"

var glyph: Texture2D = null
var text: String = ""
var ring_color: Color = UiTokens.OCEAN_BLUE
## 0 to 1: the ring's sweep now.
var fraction: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = Vector2(WIDTH, HEIGHT)
	visible = false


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
		blink = left <= end_warn_s and fposmod(left * BLINK_HZ, 1.0) < 0.5
	modulate.a = BLINK_DIM if blink else 1.0
	queue_redraw()


func is_blinking() -> bool:
	return visible and modulate.a < 1.0


func _draw() -> void:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = UiTokens.CREAM
	plate.set_border_width_all(UiTokens.BORDER_THIN)
	plate.border_color = UiTokens.NAVY
	plate.set_corner_radius_all(int(HEIGHT * 0.5))
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	var centre: Vector2 = Vector2(HEIGHT * 0.5, HEIGHT * 0.5) if not text.is_empty() else size * 0.5
	var radius: float = HEIGHT * 0.5 - UiTokens.BORDER_THIN - RING_WIDTH * 0.5 - 2.0
	draw_arc(centre, radius, 0.0, TAU, 48, Color(UiTokens.NAVY, 0.18), RING_WIDTH, true)
	if fraction > 0.0:
		draw_arc(centre, radius, -PI * 0.5, -PI * 0.5 + TAU * fraction, 48, ring_color, RING_WIDTH, true)
	if glyph != null:
		var side: float = (radius - RING_WIDTH * 0.5) * 2.0 - GLYPH_INSET * 0.5
		draw_texture_rect(glyph, Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side)), false)
	if not text.is_empty():
		var font: Font = get_theme_default_font()
		var font_size: int = UiTokens.FONT_CAPTION
		var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		var left: float = HEIGHT + (size.x - HEIGHT - text_size.x) * 0.5 - 6.0
		var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(left, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, UiTokens.NAVY)
