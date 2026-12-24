class_name HudScreen
extends UiScreen
## The in-game HUD (m1-design.md sections 2 and 10): score and best at the top
## left, the Next preview and the Pause button at the top right, all above the
## pool. In Buttons tilt mode the two tilt buttons sit in the bottom corners.
## Driven by `GameEvents`, and (M2-09, m2-design.md 8.2) by the shared
## `PowerUps` and `WaveMeter` for the power-up tray (Board decision 2026-12-05):
## one round power-up button under the Next porthole with the wave meter ring,
## that fans three slots (Pop, Shrink, Wave) out downward and to the left of it,
## into the empty water above the limit line; the hint pill and a toast
## slot at the top centre; a white ring on every valid target while Pop or Shrink
## is armed. A tap on a slot calls `PowerUps.tap_slot`.
##
## Touches (m1-design.md section 4, "Play area"): the buttons, the open fan's
## slots and the Next porthole (with its NEXT tag) stop touches, so a tap on them
## never drops a piece; the game's `control_under` reads the same rectangles for
## raw touches. While the fan is open and nothing is armed a scrim takes the tap
## outside the slots (it closes the fan and drops nothing). Everything else
## ignores the mouse (the hint pill, the toast slot, the target rings), so a tap
## anywhere else in the play area still drops.
##
## Phase 4 (phase4-screens.md part 4, SOU-247): the same rectangles on the Phase 4
## art. Pause is the `hud_pause` picture; the Best, goal and hint pills are
## `hud_pill`; the Next porthole is the `hud_porthole` picture with the creature
## drawn inside; the NEXT tag is `hud_next_tag`; the event chips are `hud_chip` and
## move with the top inset; the amber drops part is `hud_chip_amber`; the Book
## toast is on `hud_toast`. The power-up button and the slots draw their own plates
## (`tray_*`). Reduce Motion (`reduce_motion`) also stops the drops pulse and the
## meter's halo pulse and wobble (4.3).

## The tilt buttons feed the core through the `tilt_left` / `tilt_right` input
## actions, which the core reads every frame (`Hud.tilt_direction()`).
const ACTION_TILT_LEFT: String = "tilt_left"
const ACTION_TILT_RIGHT: String = "tilt_right"
## Preview scale: pixels per pool unit (about half the pool scale), capped so
## a puffer fits the Next slot. Sizes 1 to 5 keep their relative size.
const PREVIEW_PX_PER_UNIT: float = 8.0
## The porthole is 150 px wide, so a creature keeps a radius of 40 to 48 px
## (80 px or more across) and stays readable; size order stays visible in the art.
const PREVIEW_MIN_RADIUS: float = 52.0
const PREVIEW_MAX_RADIUS: float = 64.0

## The score sits in the top-left corner under Pause and the Best pill, from the
## Pause button's left edge. Width it may use at the peak of its bump (px): from
## x 24 to 412 at the base width, which stays 4 px left of the drop timer ring
## around the waiting piece (the ring's left edge is x 416 at 1080 px wide).
const SCORE_ROOM: float = 388.0
## Gap between the bottom of the Best pill and the top of the score at its peak (px).
const SCORE_GAP_Y: float = 6.0
## Height of a digit in Baloo 2 ExtraBold, as a fraction of the font size (generous:
## measured 0.639 with the overshoot, SOU-269; it was 0.75 for Fredoka).
const SCORE_DIGIT_EM: float = 0.68
## The score's font is fixed: the largest size at which the widest 6-character
## value (`UiFormat.score_compact`) fits `SCORE_ROOM` at the peak of its bump,
## never above this.
const SCORE_FONT_MAX: int = 118
## Widest-looking values of the short form, measured to size the font.
const SCORE_WIDEST: PackedStringArray = ["888,8K", "999,9K", "100,0K", "88,8M", "8,88M", "888M", "88 888"]
## Hint pill texts (m2-design.md 8.2).
const HINT_TARGET: String = "Tap a piece"
const HINT_WAVE: String = "Tap again for wave"

@onready var _top_bar: Container = %TopBar
@onready var _best_panel: Control = %BestPanel
@onready var _score_holder: Control = %ScoreHolder
@onready var _score_label: ScoreDisplay = %ScoreLabel
@onready var _best_label: Label = %BestLabel
@onready var _next_view: CreaturePreview = %NextView
@onready var _pause_button: Button = %PauseButton
@onready var _tray: Control = %Tray
@onready var _pop_slot: PowerUpSlot = %PopSlot
@onready var _shrink_slot: PowerUpSlot = %ShrinkSlot
@onready var _wave_slot: PowerUpSlot = %WaveSlot
@onready var _hint_pill: Control = %HintPill
@onready var _hint_label: Label = %HintLabel
@onready var _toast_slot: Control = %ToastSlot
@onready var _target_rings: Control = %TargetRings
@onready var _assist_slot: PowerUpSlot = %AssistSlot
@onready var _gift_ring: Control = %GiftRing
@onready var _power_button: PowerUpButton = %PowerButton
@onready var _fan_scrim: Control = %FanScrim
@onready var _goal_panel: Control = %GoalPanel
@onready var _goal_icon: TextureRect = %GoalIcon
@onready var _goal_ring: RingMeter = %GoalRing
@onready var _goal_creature: CreaturePreview = %GoalCreature
@onready var _goal_check: Control = %GoalCheck
@onready var _goal_label: Label = %GoalLabel
@onready var _goal_row: HBoxContainer = %GoalRow
@onready var _goal_bar: GoalBar = %GoalBar
@onready var _drops_chip: PanelContainer = %DropsChip
@onready var _drops_ring: RingMeter = %DropsRing
@onready var _drops_label: Label = %DropsLabel

## Level mode (m3-design.md 7.4): the goal pill takes the Best pill's place and
## the drops chip sits under the score. Everything below is for level mode only;
## the endless HUD never shows any of it.
const GOAL_SCORE: String = "score"
const GOAL_MAKE: String = "make"
const GOAL_SURVIVE: String = "survive"
## The goal pill's number: the largest font and the smallest. It gets the goal
## box's width less the icon beside it and the 16 px gap (Board, SOU-245 review).
## SOU-269: the smallest is 28 (was 30) so "90/90" beside the Survive ring fits the
## goal box, 4 px narrower since Baloo 2's three-digit drops part is 4 px wider.
const GOAL_FONT_MAX: int = 54
const GOAL_FONT_MIN: int = 28
const GOAL_CREATURE_RADIUS: float = 40.0
## A Make creature not made yet: a dim silhouette; made: lit, with a check.
const GOAL_DIM: Color = Color(0.25, 0.28, 0.4, 0.55)
## The drops part is the right half of the goal pill (Board decision 2026-12-06:
## no separate chip), after a thin divider: a blue drop icon and a big number.
## Amber and pulsing from 5 left (the game decides, `level_drops_changed`); the
## amber plate is `hud_chip_amber` (phase4-screens.md 4.3).
const CHIP_PULSE_HZ: float = 2.0
const CHIP_PULSE_GROW: float = 0.06
const CHIP_AMBER_ART: Texture2D = preload("res://assets/ui/art/phase4/hud_chip_amber.png")
const CHIP_FONT: int = 56
## The Book toast's plate (4.2 item 12).
const TOAST_ART: Texture2D = preload("res://assets/ui/art/phase4/hud_toast.png")
## The drops number is clamped to 3 digits and its holder is always as wide as
## "000", so the pill never changes width and the divider never moves.
const DROPS_MAX: int = 999

## Gift ring (m3-design.md 8.1): a gold ring round the Next porthole and 4
## sparkles twinkling on it for `gift_ring_s`. Reduce Motion: the plain ring only.
const GIFT_SPARKLE: Texture2D = preload("res://assets/ui/art/levels/gift_sparkle.svg")
const GIFT_RING_GAP: float = 8.0
const GIFT_RING_WIDTH: float = 8.0
const GIFT_SPARKLE_COUNT: int = 4
const GIFT_SPARKLE_MAX: float = 48.0
const GIFT_SPARKLE_MIN: float = 24.0
## The assist Pop's slot in the fan: left of Pop, in the same row.
const ASSIST_FAN_OFFSET: Vector2 = Vector2(-345.0, 0.0)
## The boon chips (m5 8.1; SOU-184): the SOU-187 glyphs, the Bloom ring in the
## plankton green (never white, the limit red, the timer gold or the marker
## magenta; the Slack ring is ocean blue), and their place in HUD pixels.
const BLOOM_CHIP_GLYPH: Texture2D = preload("res://assets/ui/art/m5/chip_bloom.svg")
const SLACK_CHIP_GLYPH: Texture2D = preload("res://assets/ui/art/m5/chip_slack.svg")
const BLOOM_RING: Color = Color("#7FB800")
## Measured on the live HUD (SOU-184): at 1080 wide the score's digits end
## above y 270, the waiting piece's timer ring (largest droppable piece, at
## its pulse peak) starts at x 390, the arrow band is y 380 to 550 at 1920,
## and the power button starts at x 886. The Bloom chip (152 px), a 10 px gap
## and the Slack chip with its "Calm" label (200 px) fill x 24 to 386 at y 278
## to 374. The HUD is anchored to the top, so taller phones keep the same place;
## a top inset moves them down with the rest of the top bar (phase4-screens.md
## 4.2 item 11: a notch would otherwise put them over the score).
const EVENT_CHIP_LEFT: float = 24.0
const EVENT_CHIP_TOP: float = UiTokens.HUD_CHIP_Y
const EVENT_CHIP_GAP: float = 10.0

var _bloom_chip: EventChip = null
var _slack_chip: EventChip = null

var _gift_left: float = 0.0
var _gift_total: float = 0.0
## The free assist Pop is there in this attempt, and armed.
var _assist_available: bool = false
var _assist_armed: bool = false
var _owned_total: int = 0
var _level_mode: bool = false
var _level_game: Object = null
var _goal_type: String = ""
var _goal_value: int = 0
var _goal_target: int = 0
var _drops_left: int = 0
var _drops_warning: bool = false
var _end_total: float = 0.0
var _end_left: float = -1.0
var _level_over: bool = false
var _chip_clock: float = 0.0
var _chip_style_cream: StyleBox = null
var _chip_style_amber: StyleBoxTexture = null
var _goal_made_shown: bool = false
## The top safe-area inset (base px) the HUD was given; the chips move with it.
var _inset_top: float = 0.0

## The fan is open (or opening); how far out it is, 0 to 1; its tween.
var _fan_open: bool = false
var _fan_progress: float = 0.0
var _fan_tween: Tween = null
## The armed kind the slots and the pill show now ("" = nothing armed).
var _shown_armed: String = ""
var _balance: Balance
var _textures: CreatureTextures
var _refit_queued: bool = false
var _wave: WaveMeter
var _power_ups: PowerUps
var _targets: Array[Piece] = []
var _ring_clock: float = 0.0
var _toast: Control = null
var _toast_tween: Tween = null
## A special piece shown in the Next porthole (null when a creature is shown).
var _next_special: PieceVisual = null


func _ready() -> void:
	_balance = Balance.load_default()
	_textures = CreatureTextures.new()
	# The autoload is reached through the tree, not its bare name, so this
	# script also compiles where autoloads do not exist (a `--script` tool such
	# as tools/render_skin_evidence.gd); it is connected only when present.
	var events: Node = get_node_or_null("/root/GameEvents")
	if events != null:
		_pause_button.pressed.connect(Callable(events, &"request_pause"))
	# The score sits under the Best pill; the refit waits until the layout has
	# settled (a container moves a child without always resizing it).
	_top_bar.sort_children.connect(_queue_refit)
	_best_panel.item_rect_changed.connect(_queue_refit)
	_score_holder.item_rect_changed.connect(_queue_refit)
	_goal_panel.item_rect_changed.connect(_queue_refit)
	_goal_panel.visibility_changed.connect(_queue_refit)
	visibility_changed.connect(_queue_refit)
	_setup_level_elements()
	_setup_event_chips()
	if events != null:
		events.connect(&"score_changed", on_score_changed)
		events.connect(&"next_changed", on_next_changed)
		events.connect(&"game_started", _on_game_started)
	_next_view.resized.connect(_centre_next_special)
	_target_rings.draw.connect(_draw_target_rings)
	_gift_ring.draw.connect(_draw_gift_ring)
	_wave = WaveMeter.shared()
	_wave.changed.connect(on_wave_changed)
	on_wave_changed(_wave.value, _wave.maximum, _wave.is_ready())
	for tray_slot: PowerUpSlot in _slots():
		tray_slot.tapped.connect(_on_slot_tapped)
		tray_slot.visible = false
	_power_button.tapped.connect(_on_power_button_tapped)
	_power_button.reduce_motion = reduce_motion
	_fan_scrim.gui_input.connect(_on_scrim_input)
	(_hint_pill.get_parent() as Control).resized.connect(_on_hint_slot_resized)
	bind_power_ups(PowerUps.shared())


## The insets move the whole top bar (the `%Safe` margin) and the event chips,
## which sit outside it (phase4-screens.md 4.2 item 11, C14).
func set_insets(top: float, bottom: float) -> void:
	super.set_insets(top, bottom)
	_inset_top = maxf(top, 0.0)
	_place_event_chips()


func on_score_changed(score: int, best: int) -> void:
	# Every new game announces its score: a bound game tells endless from level.
	if _level_game != null and is_instance_valid(_level_game) and _level_game.has_method("in_level_mode"):
		var in_level: bool = bool(_level_game.call("in_level_mode"))
		if in_level != _level_mode:
			set_level_mode(in_level)
	_best_label.text = UiFormat.score_compact(best)
	_fit_score_font()
	_score_label.show_score(score)
	_place_score()


## Refits once, after the containers have placed everything this frame.
func _queue_refit() -> void:
	if _refit_queued:
		return
	_refit_queued = true
	_refit_score.call_deferred()


func _refit_score() -> void:
	_refit_queued = false
	_fit_score_font()
	_place_score()


func _layout_ready() -> bool:
	return is_node_ready() and _score_holder.size.x > 1.0 and _pill_anchor().size.x > 1.0


## The pill the score sits under: the Best pill, or the goal pill in a level
## (the two are the same size and place).
func _pill_anchor() -> Control:
	return _goal_panel if _level_mode else _best_panel


## Sets the score's fixed font: the widest short-form value, at the peak of its
## bump, fits `SCORE_ROOM`. It depends on the room only, never on the value, so
## the number never shrinks while playing.
func _fit_score_font() -> void:
	if not _layout_ready():
		return
	var room_width: float = SCORE_ROOM
	var outline: float = float(_score_label.get_theme_constant("outline_size"))
	var font: Font = _score_label.get_theme_font("font")
	var reference: int = 100
	var widest: float = 1.0
	for value: String in SCORE_WIDEST:
		widest = maxf(widest, font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, reference).x)
	var glyph_room: float = room_width / UiMotion.BUMP_PEAK - outline
	var fitted: int = int(floorf(float(reference) * glyph_room / widest))
	_score_label.set_fixed_font_size(clampi(fitted, UiTokens.FONT_BODY, SCORE_FONT_MAX))


## Puts the score left-aligned at the Pause button's left edge, right under the
## Best pill. The bump scales the label around its centre, so the label is moved
## right by half the growth: at the peak its left edge is exactly the Pause
## button's, and at rest the number is a few px in.
func _place_score() -> void:
	if not _layout_ready():
		return
	var label_width: float = _score_label.visual_width()
	var left: float = (UiMotion.BUMP_PEAK - 1.0) * 0.5 * label_width
	_score_label.offset_left = left
	_score_label.offset_right = left + label_width
	# Vertically the peak's top sits SCORE_GAP_Y under the Best pill; the label
	# centres its one line, and the digits are about centred on it.
	var outline: float = float(_score_label.get_theme_constant("outline_size"))
	var peak_height: float = (SCORE_DIGIT_EM * float(_score_label.get_theme_font_size("font_size")) + outline) * UiMotion.BUMP_PEAK
	var centre_global: float = _pill_anchor().get_global_rect().end.y + SCORE_GAP_Y + peak_height * 0.5
	var centre: float = centre_global - _score_holder.global_position.y
	var half_height: float = 90.0
	_score_label.offset_top = centre - half_height
	_score_label.offset_bottom = centre + half_height


## The creature set of the game starting now (m6-design.md 7.2, AC-18): the
## bound game's textures, which it reads from the equipped set at every game and
## level start. The Next porthole redraws on the `next_changed` that follows;
## a Make goal pill already shown redraws here.
func _on_game_started(_variant: String, _tilt_control: String) -> void:
	if _level_game == null or not is_instance_valid(_level_game):
		return
	var game_textures: CreatureTextures = _level_game.get("textures") as CreatureTextures
	if game_textures == null or game_textures == _textures:
		return
	_textures = game_textures
	if _goal_creature.shown_size > 0:
		_goal_creature.show_creature(_goal_creature.shown_size, _balance, _textures, GOAL_CREATURE_RADIUS)


## `creature_size` is the size of the next piece, or a special's negative
## `SpecialPieces` code (m2-design.md 5.1: a special shows in Next like any
## piece, with its own art, so it is telegraphed before it waits).
func on_next_changed(creature_size: int) -> void:
	_clear_next_special()
	_end_gift_ring()
	if _balance != null and SpecialPieces.is_special(creature_size):
		_next_view.show_creature(0, _balance, _textures, PREVIEW_MAX_RADIUS)
		_show_next_special(creature_size)
		return
	var radius: float = PREVIEW_MAX_RADIUS
	if _balance != null and creature_size >= 1 and creature_size <= _balance.max_size():
		radius = clampf(_balance.radius_units(creature_size) * PREVIEW_PX_PER_UNIT, PREVIEW_MIN_RADIUS, PREVIEW_MAX_RADIUS)
	_next_view.show_creature(creature_size, _balance, _textures, radius)


## Draws a special in the Next porthole, sized like a creature of its radius.
func _show_next_special(code: int) -> void:
	var radius: float = clampf(SpecialPieces.radius_units(code, _balance) * PREVIEW_PX_PER_UNIT, PREVIEW_MIN_RADIUS, PREVIEW_MAX_RADIUS)
	_next_special = PieceVisual.new()
	_next_special.name = "NextSpecial"
	_next_special.setup_special(code, _balance, _textures, radius)
	_next_view.add_child(_next_special)
	_centre_next_special()


func _clear_next_special() -> void:
	if _next_special == null:
		return
	if is_instance_valid(_next_special):
		_next_view.remove_child(_next_special)
		_next_special.queue_free()
	_next_special = null


func _centre_next_special() -> void:
	if _next_special != null and is_instance_valid(_next_special):
		_next_special.position = _next_view.size * 0.5


## The special code drawn in the Next preview (SpecialPieces.NONE when a
## creature or nothing is shown).
func next_special() -> int:
	return _next_special.special if _next_special != null else SpecialPieces.NONE


## The wave meter changed: the ring on the power-up button shows `value` of `maximum`.
func on_wave_changed(value: int, maximum: int, _lit: bool) -> void:
	_power_button.set_meter(value, maximum)


# --- Power-up button and fan (m2-design.md 3.3, 8.2, 9.1) ------------------------------

## Binds the tray to a `PowerUps` (the shared one by default; tests pass their
## own). The state is read at once, for a tray built after the signals fired.
func bind_power_ups(power_ups: PowerUps) -> void:
	if _power_ups != null:
		_unbind_power_ups()
	_power_ups = power_ups
	_power_ups.armed.connect(_on_armed)
	_power_ups.cancelled.connect(_on_cancelled)
	_power_ups.used.connect(_on_used)
	_power_ups.counts_changed.connect(_on_counts_changed)
	_power_ups.slot_rejected.connect(_on_slot_rejected)
	_power_ups.valid_targets_changed.connect(_on_valid_targets_changed)
	_power_ups.availability_changed.connect(_on_availability_changed)
	_on_counts_changed(power_ups.count(PowerUps.POP), power_ups.count(PowerUps.SHRINK), power_ups.count(PowerUps.WAVE))
	_on_availability_changed(power_ups.is_slot_enabled(PowerUps.POP), power_ups.is_slot_enabled(PowerUps.WAVE))
	_shown_armed = "?"
	_close_fan_now()
	_set_targets([])
	_sync_state()
	if power_ups.is_armed():
		_set_targets(power_ups.valid_targets)
	_power_button.set_meter(_wave.value, _wave.maximum)


func _unbind_power_ups() -> void:
	_power_ups.armed.disconnect(_on_armed)
	_power_ups.cancelled.disconnect(_on_cancelled)
	_power_ups.used.disconnect(_on_used)
	_power_ups.counts_changed.disconnect(_on_counts_changed)
	_power_ups.slot_rejected.disconnect(_on_slot_rejected)
	_power_ups.valid_targets_changed.disconnect(_on_valid_targets_changed)
	_power_ups.availability_changed.disconnect(_on_availability_changed)


func _slots() -> Array[PowerUpSlot]:
	return [_pop_slot, _shrink_slot, _wave_slot, _assist_slot]


## The slot of `kind` (`PowerUps.POP`, `SHRINK`, `WAVE` or `PowerUpSlot.ASSIST`).
func slot(kind: String) -> PowerUpSlot:
	match kind:
		PowerUps.POP:
			return _pop_slot
		PowerUps.SHRINK:
			return _shrink_slot
		PowerUpSlot.ASSIST:
			return _assist_slot
	return _wave_slot


## A slot is fanned out when the fan is open; the assist slot only while the
## free Pop is there.
func _slot_wanted(tray_slot: PowerUpSlot) -> bool:
	return _assist_available or not tray_slot.is_ribbon()


## The slot's place at full fan: the three of `UiTokens.FAN_OFFSETS`, then the assist.
func _fan_offset(index: int) -> Vector2:
	return UiTokens.FAN_OFFSETS[index] if index < UiTokens.FAN_OFFSETS.size() else ASSIST_FAN_OFFSET


## The tray (the button and its fan).
func tray() -> Control:
	return _tray


## The round power-up button.
func power_button() -> PowerUpButton:
	return _power_button


func fan_open() -> bool:
	return _fan_open


func _on_slot_tapped(kind: String) -> void:
	if kind == PowerUpSlot.ASSIST:
		# The free Pop is the game's: it arms there and spends no item.
		if _level_game != null and is_instance_valid(_level_game):
			_level_game.call("tap_assist_slot")
		return
	_power_ups.tap_slot(kind)


## A tap on the button: opens the fan, closes it, or (a slot armed) cancels the arm.
func _on_power_button_tapped() -> void:
	if _power_ups == null or not _power_ups.is_enabled():
		return
	if _power_ups.is_armed():
		_power_ups.cancel(PowerUps.CancelReason.SLOT)
		return
	if _fan_open:
		close_fan()
	else:
		open_fan()


## Fans the three slots out above the button. Nothing while the tray is off.
func open_fan() -> void:
	if _fan_open or _power_ups == null or not _power_ups.is_enabled():
		return
	_fan_open = true
	for tray_slot: PowerUpSlot in _slots():
		tray_slot.visible = _slot_wanted(tray_slot)
	_power_button.set_open(true)
	_tween_fan(1.0)
	# One gentle pulse of the free Pop's slot once the fan is out (not with Reduce Motion).
	if _assist_available and not _motion_reduced():
		_assist_slot.pulse(UiTokens.FAN_OPEN_S)
	_update_scrim()


## Folds the fan back into the button.
func close_fan() -> void:
	if not _fan_open:
		return
	_fan_open = false
	_power_button.set_open(false)
	_tween_fan(0.0)
	_update_scrim()


func _close_fan_now() -> void:
	_fan_open = false
	if _fan_tween != null:
		_fan_tween.kill()
		_fan_tween = null
	_power_button.set_open(false)
	_set_fan(0.0)
	_hide_slots()
	_update_scrim()


## Android Back (8.5): cancels an arm, or else closes an open fan; one press is
## one step. False when neither applies, so Back goes on to Pause.
func handle_back() -> bool:
	if _power_ups != null and _power_ups.handle_back():
		close_fan()
		return true
	if _fan_open:
		close_fan()
		return true
	return false


func _tween_fan(target: float) -> void:
	if _fan_tween != null:
		_fan_tween.kill()
	_fan_tween = create_tween()
	_fan_tween.tween_method(_set_fan, _fan_progress, target, UiTokens.FAN_OPEN_S).set_trans(Tween.TRANS_SINE)
	if target <= 0.0:
		_fan_tween.tween_callback(_hide_slots)


func _hide_slots() -> void:
	if _fan_open:
		return
	for tray_slot: PowerUpSlot in _slots():
		tray_slot.visible = false


## Places the slots on the arc: Pop left, Shrink down-left, Wave below, each at
## `progress` of the way from the button's centre to its place.
func _set_fan(progress: float) -> void:
	_fan_progress = progress
	var centre: Vector2 = Vector2(UiTokens.POWER_BUTTON, UiTokens.POWER_BUTTON) * 0.5
	var slots: Array[PowerUpSlot] = _slots()
	for index: int in slots.size():
		var offset: Vector2 = _fan_offset(index) * progress
		var tray_slot: PowerUpSlot = slots[index]
		tray_slot.size = Vector2(UiTokens.SLOT_SIZE, UiTokens.SLOT_SIZE)
		tray_slot.pivot_offset = tray_slot.size * 0.5
		tray_slot.position = centre + offset - tray_slot.size * 0.5
		tray_slot.scale = Vector2.ONE * lerpf(0.5, 1.0, progress)
		tray_slot.modulate.a = progress


## While the fan is open and nothing is armed, a full-screen scrim (under the
## HUD's own buttons) takes a tap outside the slots: it closes the fan and, as a
## control, drops nothing. Armed, a tap goes to the game (pick or cancel).
func _update_scrim() -> void:
	var catching: bool = _fan_open and _shown_armed == ""
	_fan_scrim.mouse_filter = Control.MOUSE_FILTER_STOP if catching else Control.MOUSE_FILTER_IGNORE


func _on_scrim_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		# Deferred: the touch's raw event reaches the game after this emulated
		# mouse press, and the game must still see the scrim under it then.
		close_fan.call_deferred()


## The armed look follows `PowerUps.armed_kind` itself (also polled every frame),
## so a silent disarm (a new game, Home) can never leave a slot or the pill
## showing an arm that is not there. Only the armed slot looks armed, and the
## pill shows only while something is armed.
func _sync_state() -> void:
	if _power_ups == null:
		return
	var kind: String = _power_ups.armed_kind
	if kind == PowerUps.NONE and _assist_armed:
		kind = PowerUpSlot.ASSIST
	if kind != _shown_armed:
		_shown_armed = kind
		for tray_slot: PowerUpSlot in _slots():
			tray_slot.set_armed(kind != PowerUps.NONE and tray_slot.kind == kind)
		if kind == PowerUps.NONE:
			_hide_hint()
			close_fan()
		else:
			_show_hint(HINT_WAVE if kind == PowerUps.WAVE else HINT_TARGET)
		_update_scrim()
	if _fan_open and not _power_ups.is_enabled():
		close_fan()


func _on_armed(_kind: String) -> void:
	_sync_state()


func _on_cancelled(_kind: String, reason: PowerUps.CancelReason) -> void:
	# MOVED: another slot takes the arm in the same call, so the fan stays.
	if reason == PowerUps.CancelReason.MOVED:
		return
	_set_targets([])
	_sync_state()


func _on_used(_kind: String) -> void:
	_set_targets([])
	_sync_state()


func _on_counts_changed(pop: int, shrink: int, wave: int) -> void:
	_pop_slot.set_count(pop)
	_shrink_slot.set_count(shrink)
	_wave_slot.set_count(wave)
	_owned_total = pop + shrink + wave
	_refresh_owns()


## The button's dot (and its full brightness) shows for an owned item and for the
## free assist Pop, so the player sees that help is in the fan.
func _refresh_owns() -> void:
	_power_button.set_owns_any(_owned_total > 0 or _assist_available)
	_power_button.set_gift_dot(_assist_available)


func _on_slot_rejected(kind: String) -> void:
	slot(kind).shake()


## Greys the tray (`enabled` false) or only the Wave slot (a sweep runs). The fan
## closes when the tray goes off and when a sweep starts (the free wave was used).
func _on_availability_changed(enabled: bool, wave_enabled: bool) -> void:
	_pop_slot.set_slot_enabled(enabled)
	_shrink_slot.set_slot_enabled(enabled)
	_wave_slot.set_slot_enabled(enabled and wave_enabled)
	_assist_slot.set_slot_enabled(enabled)
	_power_button.set_button_enabled(enabled)
	if _fan_open and (not enabled or not wave_enabled):
		close_fan()


func _on_valid_targets_changed(targets: Array[Piece]) -> void:
	_set_targets(targets)


# --- Valid-target rings --------------------------------------------------------------

func _set_targets(targets: Array[Piece]) -> void:
	_targets = targets.duplicate()
	_target_rings.queue_redraw()


## The pieces that carry a white ring now.
func target_ring_pieces() -> Array[Piece]:
	return _targets.duplicate()


func _process(delta: float) -> void:
	_sync_state()
	if _level_mode:
		_pulse_drops_chip(delta)
	_update_event_chips()
	if _assist_armed and _level_game != null and is_instance_valid(_level_game):
		var pops: Array[Piece] = _level_game.call("power_up_targets", PowerUps.POP)
		_set_targets(pops)
	if not _targets.is_empty() and is_visible_in_tree():
		_ring_clock += delta
		_target_rings.queue_redraw()
	_step_gift_ring(delta)


## A ring (navy edge on both sides, so it shows on light and dark water) round
## each valid target, pulsing from white to the armed kind's colour
## (`target_ring_peak`): it follows the piece's picture on screen.
func _draw_target_rings() -> void:
	var pulse: float = 0.5 - 0.5 * cos(_ring_clock * TAU / UiTokens.TARGET_RING_PULSE_S)
	for piece: Piece in _targets:
		if not is_instance_valid(piece) or not piece.is_inside_tree():
			continue
		var canvas: Transform2D = piece.get_global_transform_with_canvas()
		var centre: Vector2 = _target_rings.get_global_transform().affine_inverse() * canvas.origin
		var radius: float = piece.radius_px * canvas.get_scale().x + UiTokens.TARGET_RING_GAP + 4.0 * pulse
		var edge: float = UiTokens.TARGET_RING_WIDTH + 6.0
		var fill: Color = target_ring_colour(target_ring_peak(), pulse)
		_target_rings.draw_arc(centre, radius, 0.0, TAU, 48, UiTokens.NAVY, edge, true)
		_target_rings.draw_arc(centre, radius, 0.0, TAU, 48, fill, UiTokens.TARGET_RING_WIDTH, true)


## SOU-251 (phase4-effects.md part 5): the target ring's colour at the pulse's
## peak by the armed kind: GOLD_LIGHT for Pop and the assist Pop, OCEAN_CYAN
## (FX_CYAN) for Shrink; white with nothing armed.
func target_ring_peak() -> Color:
	if _assist_armed:
		return UiTokens.GOLD_LIGHT
	var kind: String = _power_ups.armed_kind if _power_ups != null else PowerUps.NONE
	if kind == PowerUps.POP:
		return UiTokens.GOLD_LIGHT
	if kind == PowerUps.SHRINK:
		return UiTokens.OCEAN_CYAN
	return UiTokens.WHITE


## The ring's fill at `pulse` (0 at the trough, 1 at the peak): white at the
## trough to `peak` at the peak, alpha 0.65 to 1 as before.
static func target_ring_colour(peak: Color, pulse: float) -> Color:
	var p: float = clampf(pulse, 0.0, 1.0)
	var colour: Color = UiTokens.WHITE.lerp(peak, p)
	colour.a = 0.65 + 0.35 * p
	return colour


# --- Hint pill and toast slot -------------------------------------------------------------

func _show_hint(text: String) -> void:
	_hint_label.text = text
	_fit_hint_font()
	_hint_pill.visible = true
	_toast_slot.visible = false


func _hide_hint() -> void:
	_hint_pill.visible = false
	_toast_slot.visible = true


## The largest caption size (42 down to 30) at which the text fits the slot's
## real width less 48 on one line (phase4-screens.md 4.2 item 4: 370 wide in
## the endless game, 248 beside the goal pill). A text still too wide at 30
## wraps onto two lines of the 106 px pill instead of running out of it.
func _fit_hint_font() -> void:
	var font: Font = _hint_label.get_theme_font("font")
	var room: float = hint_text_room()
	var fitted: int = UiTokens.FONT_CAPTION
	while fitted > UiTokens.HINT_FONT_MIN and font.get_string_size(_hint_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	var one_line: bool = font.get_string_size(_hint_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x <= room
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF if one_line else TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_font_size_override("font_size", fitted)


## The room the hint's text may use: the slot's real width less 48.
func hint_text_room() -> float:
	var slot_width: float = (_hint_pill.get_parent() as Control).size.x
	return maxf(slot_width, 1.0) - UiTokens.HUD_HINT_PAD


## The slot changes width with the mode (the goal pill is wider than Best): the
## text showing is fitted again.
func _on_hint_slot_resized() -> void:
	if _hint_pill.visible:
		_fit_hint_font()


## The hint's font size now (tests).
func hint_font_size() -> int:
	return _hint_label.get_theme_font_size("font_size")


## The hint text's drawn width on one line, or the widest of its lines (tests).
func hint_text_width() -> float:
	var font: Font = _hint_label.get_theme_font("font")
	var font_size: int = hint_font_size()
	if _hint_label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		return font.get_string_size(_hint_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	return font.get_multiline_string_size(_hint_label.text, HORIZONTAL_ALIGNMENT_LEFT, hint_text_room(), font_size).x


## The hint's lines now: 1, or 2 when the text wraps.
func hint_line_count() -> int:
	return _hint_label.get_line_count()


## True when the hint pill is showing.
func hint_visible() -> bool:
	return _hint_pill.visible


func hint_text() -> String:
	return _hint_label.text


## The pill's rectangle (the toast slot has the same one).
func hint_rect() -> Rect2:
	return _hint_pill.get_global_rect()


func toast_rect() -> Rect2:
	return _toast_slot.get_global_rect()


## Shows `content` (the Ocean Book Task builds the creature, "NEW", name and
## "+N") in the toast slot: it rises 24 px in 0.25 s, holds, then fades in 0.2 s
## and is freed. The pill wins: with the pill showing nothing is shown and
## false is returned. A new toast replaces the one on screen.
func show_toast(content: Control, hold_s: float = UiTokens.TOAST_HOLD_S) -> bool:
	if _hint_pill.visible:
		content.queue_free()
		return false
	clear_toast()
	_toast = content
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_slot.add_child(content)
	content.modulate.a = 0.0
	content.position.y = UiTokens.TOAST_RISE_PX
	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(content, "modulate:a", 1.0, UiTokens.TOAST_IN_S)
	_toast_tween.tween_property(content, "position:y", 0.0, UiTokens.TOAST_IN_S)
	_toast_tween.chain().tween_interval(hold_s)
	_toast_tween.chain().tween_property(content, "modulate:a", 0.0, UiTokens.TOAST_OUT_S)
	_toast_tween.chain().tween_callback(clear_toast)
	return true


## The Ocean Book unlock toast (m2-design.md 4.4): the creature `creature_size`
## (1..11), "NEW", its name and "+N" coins (`book_unlock_coins`), for `book_toast_s`
## seconds in the toast slot. It never shows with the hint pill (the pill wins:
## false is returned and nothing is shown, the caller may retry within its 8 s).
## The sizes under `book_toast_min_size` unlock silently: the caller decides. The
## wiring Task (M2-12) calls this; it only draws.
func show_book_toast(creature_size: int) -> bool:
	if _balance == null or creature_size < 1 or creature_size > _balance.max_size():
		return false
	if _hint_pill.visible:
		return false
	var rewards: PackedInt32Array = _balance.get_int_array("book_unlock_coins")
	var coins: int = rewards[creature_size - 1] if creature_size <= rewards.size() else 0
	var toast: BookToast = BookToast.new()
	toast.setup(creature_size, _balance, _textures, coins)
	toast.add_theme_stylebox_override("panel", _toast_plate())
	clear_toast()
	_toast = toast
	_toast_tween = toast.play(_book_toast_layer(), reduce_motion)
	_toast_tween.finished.connect(clear_toast)
	return true


## The Book toast's plate: `hud_toast` (nine-patch 40 / 40 / 40 / 46) with the
## toast's own content margins, so its contents sit where they always did.
func _toast_plate() -> StyleBoxTexture:
	var plate: StyleBoxTexture = _nine_patch(TOAST_ART, UiTokens.HUD_TOAST_MARGINS)
	plate.content_margin_left = float(UiTokens.BOOK_TOAST_PAD)
	plate.content_margin_right = float(UiTokens.BOOK_TOAST_PAD)
	plate.content_margin_top = float(UiTokens.BOOK_TOAST_PAD) - 4.0
	plate.content_margin_bottom = float(UiTokens.BOOK_TOAST_PAD) - 4.0
	return plate


static func _nine_patch(texture: Texture2D, margins: Vector4) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = margins.x
	style.texture_margin_top = margins.y
	style.texture_margin_right = margins.z
	style.texture_margin_bottom = margins.w
	return style


## Reduce Motion: the Ocean Book toast fades in the centre without rising, and
## (phase4-screens.md 4.3) the drops part does not pulse and the full meter's
## halo shows without its pulse and wobble.
var reduce_motion: bool = false:
	set(value):
		reduce_motion = value
		if _power_button != null:
			_power_button.reduce_motion = value
		if value and _drops_chip != null:
			_drops_chip.scale = Vector2.ONE
var _toast_layer: Control = null


## A full-rect, touch-ignoring layer over the water. It is a child of the HUD, so
## the Pause overlay (a later sibling) draws over it.
func _book_toast_layer() -> Control:
	if _toast_layer == null or not is_instance_valid(_toast_layer):
		_toast_layer = Control.new()
		_toast_layer.name = "BookToastLayer"
		_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_toast_layer)
	return _toast_layer


func clear_toast() -> void:
	if _toast_tween != null:
		_toast_tween.kill()
		_toast_tween = null
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
	_toast = null


## The toast on screen (null when none).
func toast_slot_child() -> BookToast:
	return _toast as BookToast


func toast_showing() -> bool:
	return _toast != null and is_instance_valid(_toast)


## The size drawn in the Next preview (0 when empty).
func next_size() -> int:
	return _next_view.shown_size


## No-op: tilt is phone motion only and the on-screen tilt buttons are gone.
## Kept so callers (game.gd, ui.gd) keep working until SOU-165 merges.
func show_tilt_buttons(_shown: bool) -> void:
	pass


## Lets go of both tilt actions (pause, game over, restart, buttons hidden).
func release_tilt() -> void:
	_set_tilt(ACTION_TILT_LEFT, false)
	_set_tilt(ACTION_TILT_RIGHT, false)


func score_text() -> String:
	return _score_label.text


## The pill shows a "BEST" caption over the number; this returns them together.
func best_text() -> String:
	return "Best %s" % _best_label.text


func pause_button() -> Button:
	return _pause_button


func tilt_buttons_visible() -> bool:
	return false


func _set_tilt(action: String, held: bool) -> void:
	if held:
		Input.action_press(action)
	else:
		Input.action_release(action)


# --- Boon chips: Bloom and Slack (m5-design.md 5.3, 8.1; SOU-184) ----------------------

func _setup_event_chips() -> void:
	_bloom_chip = EventChip.new()
	_bloom_chip.name = "BloomChip"
	_bloom_chip.glyph = BLOOM_CHIP_GLYPH
	_bloom_chip.text = EventChip.BLOOM_TEXT
	_bloom_chip.ring_color = BLOOM_RING
	_bloom_chip.chip_width = EventChip.BLOOM_WIDTH
	add_child(_bloom_chip)
	_slack_chip = EventChip.new()
	_slack_chip.name = "SlackChip"
	_slack_chip.glyph = SLACK_CHIP_GLYPH
	_slack_chip.text = EventChip.SLACK_TEXT
	_slack_chip.ring_color = UiTokens.OCEAN_BLUE
	_slack_chip.chip_width = EventChip.SLACK_WIDTH
	add_child(_slack_chip)
	var reduce: bool = CurrentView.system_reduce_motion()
	_bloom_chip.reduce_motion = reduce
	_slack_chip.reduce_motion = reduce


## Each frame: the chips follow the bound game's `bloom` and `slack` (their
## telegraph or effect), only in a level that is still running. When both show,
## they sit side by side.
func _update_event_chips() -> void:
	var bloom: Variant = null
	var slack: Variant = null
	if _level_mode and not _level_over and _level_game != null and is_instance_valid(_level_game):
		bloom = _level_game.get("bloom")
		slack = _level_game.get("slack")
	_drive_chip(_bloom_chip, bloom)
	_drive_chip(_slack_chip, slack)
	_place_event_chips()


func _drive_chip(chip: EventChip, event: Variant) -> void:
	if chip == null:
		return
	if event == null or not (event is Object) or not bool(event.get("enabled")):
		chip.show_state(false, false, 0.0, 1.0, 1.0, 0.0)
		return
	var warning: bool = bool(event.call("is_warning"))
	var active: bool = bool(event.call("is_active"))
	var left: float = float(event.get("warning_left")) if warning else float(event.get("effect_left"))
	chip.show_state(warning or active, warning, left, float(event.get("warn_s")), float(event.get("duration_s")), float(event.get("end_warn_s")))


## The chips sit in the free strip right under the top bar, from the left safe
## edge (m5 8.1 limits, see EVENT_CHIP_* above): below the score, the goal
## pill and Pause, left of the waiting piece and its timer ring, above the
## arrow band; the Bloom chip first, the Slack chip beside it.
func _place_event_chips() -> void:
	if _bloom_chip == null:
		return
	var x: float = EVENT_CHIP_LEFT
	var y: float = EVENT_CHIP_TOP + _inset_top
	for chip: EventChip in [_bloom_chip, _slack_chip]:
		if not chip.visible:
			continue
		chip.position = Vector2(x, y)
		x += chip.chip_width + EVENT_CHIP_GAP


func bloom_chip() -> EventChip:
	return _bloom_chip


func slack_chip() -> EventChip:
	return _slack_chip


# --- Level mode: goal pill and drops chip (m3-design.md 7.4) ------------------------------

func _setup_level_elements() -> void:
	_chip_style_cream = _drops_chip.get_theme_stylebox("panel")
	# Amber: `hud_chip_amber` (phase4-screens.md 4.3) with the cream style's content
	# margins, so the drop icon and the number never move when it turns amber.
	_chip_style_amber = _nine_patch(CHIP_AMBER_ART, UiTokens.HUD_CHIP_AMBER_MARGINS)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_chip_style_amber.set_content_margin(side, _chip_style_cream.get_content_margin(side))
	_goal_panel.custom_minimum_size = UiTokens.HUD_GOAL_PILL
	_drops_chip.resized.connect(func() -> void: _drops_chip.pivot_offset = _drops_chip.size * 0.5)
	(_drops_label.get_parent() as Control).resized.connect(_centre_drops_label)
	_drops_ring.track_color = Color(UiTokens.NAVY, 0.0)
	_centre_drops_label()


## Connects the game's level signals (SOU-160) to the pill and the chip. The
## wiring Task (M3-10) calls this with the game node; the endless game never
## emits them, and `score_changed` of a new endless game switches level mode off.
func bind_game(game: Object) -> void:
	if _level_game != null and is_instance_valid(_level_game):
		_level_game.disconnect("level_started", on_level_started)
		_level_game.disconnect("level_drops_changed", on_level_drops_changed)
		_level_game.disconnect("level_end_window_changed", on_level_end_window_changed)
		_level_game.disconnect("level_goal_progress", on_level_goal_progress)
		_level_game.disconnect("level_won", on_level_won)
		_level_game.disconnect("level_failed", on_level_failed)
		_level_game.disconnect("gift_in_next", on_gift_in_next)
		_level_game.disconnect("level_assist_changed", on_level_assist_changed)
		_level_game.disconnect("assist_armed_changed", on_assist_armed_changed)
	_level_game = game
	on_level_assist_changed(false)
	on_assist_armed_changed(false)
	if game == null:
		return
	game.connect("level_started", on_level_started)
	game.connect("level_drops_changed", on_level_drops_changed)
	game.connect("level_end_window_changed", on_level_end_window_changed)
	game.connect("level_goal_progress", on_level_goal_progress)
	game.connect("level_won", on_level_won)
	game.connect("level_failed", on_level_failed)
	game.connect("gift_in_next", on_gift_in_next)
	game.connect("level_assist_changed", on_level_assist_changed)
	game.connect("assist_armed_changed", on_assist_armed_changed)


## Level mode on: the goal pill replaces the Best pill and the drops chip shows
## under the score. Off: the endless HUD exactly as before.
func set_level_mode(on: bool) -> void:
	_level_mode = on
	_best_panel.visible = not on
	_goal_panel.visible = on
	if not on:
		_reset_level_state()
	else:
		_refresh_goal()
		_refresh_drops()
	_queue_refit()


func in_level_mode() -> bool:
	return _level_mode


func _reset_level_state() -> void:
	_level_over = false
	_end_left = -1.0
	_end_total = 0.0
	_goal_type = ""
	_goal_value = 0
	_goal_target = 0
	_goal_made_shown = false
	_drops_warning = false
	_drops_left = 0
	_drops_chip.scale = Vector2.ONE


func on_level_started(_level_id: String) -> void:
	_reset_level_state()
	set_level_mode(true)


## The drops chip: `drops_left` and whether it is amber (from 5 left, 2.3).
func on_level_drops_changed(drops_left: int, warning: bool) -> void:
	_drops_left = maxi(drops_left, 0)
	_drops_warning = warning
	_refresh_drops()


## The end window after the last drop: the ring drains from `total` to 0.
func on_level_end_window_changed(seconds_left: float, total: float) -> void:
	_end_total = maxf(total, 0.0)
	_end_left = maxf(seconds_left, 0.0)
	_refresh_drops()


func on_level_goal_progress(goal_type: String, value: int, target: int) -> void:
	_goal_type = goal_type
	_goal_value = value
	_goal_target = target
	_refresh_goal()


## The attempt ended: the chip stops pulsing.
func on_level_won(_level_id: String, _stars: int, _new_stars: int, _coins: int) -> void:
	_level_over = true
	_refresh_drops()


func on_level_failed(_level_id: String, _reason: String) -> void:
	_level_over = true
	_refresh_drops()


func _refresh_goal() -> void:
	if not is_node_ready():
		return
	var is_score: bool = _goal_type == GOAL_SCORE
	var is_make: bool = _goal_type == GOAL_MAKE
	var is_survive: bool = _goal_type == GOAL_SURVIVE
	_goal_icon.visible = is_score or _goal_type == ""
	_goal_bar.visible = is_score
	_goal_ring.visible = is_survive
	_goal_creature.visible = is_make
	_goal_label.visible = not is_make
	var fraction: float = clampf(float(_goal_value) / float(maxi(_goal_target, 1)), 0.0, 1.0)
	if is_score:
		_goal_label.text = UiFormat.score(_goal_target)
		_goal_bar.fraction = fraction
	elif is_survive:
		_goal_label.text = "%d/%d" % [_goal_value, _goal_target]
		_goal_ring.fraction = fraction
	elif is_make:
		if _goal_creature.shown_size != _goal_target:
			_goal_creature.show_creature(_goal_target, _balance, _textures, GOAL_CREATURE_RADIUS)
		var lit: bool = _goal_value >= _goal_target
		_goal_creature.modulate = Color.WHITE if lit else GOAL_DIM
		_goal_check.visible = lit
		if lit and not _goal_made_shown and is_visible_in_tree():
			UiMotion.bump(_goal_creature)
		_goal_made_shown = lit
	_fit_font(_goal_label, goal_label_room(), GOAL_FONT_MAX, GOAL_FONT_MIN)


## The goal number's room: the goal box's width less the icon (or ring) beside
## it and the row's 16 px gap.
func goal_label_room() -> float:
	var room: float = (_goal_row.get_parent() as Control).custom_minimum_size.x
	var gap: float = float(_goal_row.get_theme_constant("separation"))
	for icon: Control in [_goal_icon, _goal_ring]:
		if icon.visible:
			room -= icon.custom_minimum_size.x + gap
	return room


## True while the end window of 2.3 runs (the last drop is made).
func _end_window_shown() -> bool:
	return _end_total > 0.0 and _end_left >= 0.0


func _chip_amber() -> bool:
	return (_drops_warning or _end_window_shown()) and not _level_over


func _refresh_drops() -> void:
	if not is_node_ready():
		return
	_drops_label.text = str(mini(_drops_left, DROPS_MAX))
	_drops_label.add_theme_font_size_override("font_size", CHIP_FONT)
	_centre_drops_label()
	var ending: bool = _end_window_shown()
	_drops_ring.track_color = Color(UiTokens.NAVY, 0.3 if ending else 0.0)
	_drops_ring.fraction = clampf(_end_left / _end_total, 0.0, 1.0) if ending else 0.0
	var style: StyleBox = _chip_style_amber if (_chip_amber() and _chip_style_amber != null) else _chip_style_cream
	if style != null:
		_drops_chip.add_theme_stylebox_override("panel", style)
	if not _chip_amber():
		_drops_chip.scale = Vector2.ONE
	_queue_refit()


## The big number is taller than the chip's line, so it is centred by hand in its
## holder (a Label never shrinks below its line height).
func _centre_drops_label() -> void:
	var holder: Control = _drops_label.get_parent() as Control
	var line: Vector2 = _drops_label.get_combined_minimum_size()
	# The part is always as wide as three digits, whatever the number.
	var font: Font = _drops_label.get_theme_font("font")
	var outline: float = float(_drops_label.get_theme_constant("outline_size"))
	var room: float = ceilf(font.get_string_size("000", HORIZONTAL_ALIGNMENT_LEFT, -1.0, CHIP_FONT).x + outline * 2.0)
	if not is_equal_approx(holder.custom_minimum_size.x, room):
		holder.custom_minimum_size.x = room
	_drops_label.size = Vector2(holder.size.x, line.y)
	_drops_label.position = Vector2(0.0, (holder.size.y - line.y) * 0.5)


## Amber chip: a gentle 2 Hz grow, so it never relies on colour alone.
func _pulse_drops_chip(delta: float) -> void:
	if not _chip_amber() or reduce_motion or not is_visible_in_tree():
		_drops_chip.scale = Vector2.ONE
		return
	_chip_clock += delta
	var pulse: float = 0.5 - 0.5 * cos(_chip_clock * TAU * CHIP_PULSE_HZ)
	_drops_chip.scale = Vector2.ONE * (1.0 + CHIP_PULSE_GROW * pulse)


## The largest font (at most `max_size`, at least `min_size`) at which the label's
## text fits `room` px on one line.
func _fit_font(label: Label, room: float, max_size: int, min_size: int) -> void:
	var font: Font = label.get_theme_font("font")
	var fitted: int = max_size
	while fitted > min_size and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fitted).x > room:
		fitted -= 2
	label.add_theme_font_size_override("font_size", fitted)


# --- Gift ring round Next and the assist slot (m3-design.md 2.5, 8.1) -------------------

## A gift piece just became Next: the ring (and the sparkles) show for `gift_ring_s`.
func on_gift_in_next(_special: int) -> void:
	_gift_total = _balance.get_float("gift_ring_s") if _balance != null else 1.0
	_gift_left = _gift_total
	_gift_ring.visible = true
	_gift_ring.queue_redraw()


func _end_gift_ring() -> void:
	_gift_left = 0.0
	if _gift_ring != null:
		_gift_ring.visible = false


func _step_gift_ring(delta: float) -> void:
	if _gift_left <= 0.0:
		return
	_gift_left -= delta
	if _gift_left <= 0.0:
		_end_gift_ring()
	else:
		_gift_ring.queue_redraw()


## True while the gift ring shows round Next.
func gift_ring_visible() -> bool:
	return _gift_left > 0.0 and _gift_ring.visible


## Seconds the gift ring still has to show.
func gift_ring_left() -> float:
	return maxf(_gift_left, 0.0)


## True while sparkles twinkle on the ring (not with Reduce Motion).
func gift_sparkles_visible() -> bool:
	return gift_ring_visible() and not _motion_reduced()


func gift_ring_rect() -> Rect2:
	return _gift_ring.get_global_rect()


func _motion_reduced() -> bool:
	return reduce_motion or CurrentView.system_reduce_motion()


## A gold ring with a navy edge on both sides (it shows on light and dark water),
## round the porthole. It pulses gently and four sparkles twinkle on it, each at
## its own phase; Reduce Motion: the plain ring, no pulse and no sparkles.
func _draw_gift_ring() -> void:
	if _gift_left <= 0.0:
		return
	var centre: Vector2 = _gift_ring.size * 0.5
	var radius: float = _gift_ring.size.x * 0.5 + GIFT_RING_GAP
	var progress: float = 1.0 - _gift_left / maxf(_gift_total, 0.001)
	var reduced: bool = _motion_reduced()
	var pulse: float = 0.0 if reduced else 0.5 - 0.5 * cos(progress * TAU * 2.0)
	var fade: float = 1.0 if reduced else clampf(_gift_left / 0.2, 0.0, 1.0)
	var gold: Color = UiTokens.GOLD
	gold.a = (0.8 + 0.2 * pulse) * fade
	var navy: Color = UiTokens.NAVY
	navy.a = fade
	var width: float = GIFT_RING_WIDTH + 3.0 * pulse
	_gift_ring.draw_arc(centre, radius, 0.0, TAU, 64, navy, width + 6.0, true)
	_gift_ring.draw_arc(centre, radius, 0.0, TAU, 64, gold, width, true)
	if reduced:
		return
	for index: int in GIFT_SPARKLE_COUNT:
		var phase: float = fposmod(progress * 1.5 + float(index) / float(GIFT_SPARKLE_COUNT), 1.0)
		var twinkle: float = sin(phase * PI)
		var angle: float = -PI * 0.75 + float(index) * TAU / float(GIFT_SPARKLE_COUNT)
		var side: float = lerpf(GIFT_SPARKLE_MIN, GIFT_SPARKLE_MAX, twinkle)
		var at: Vector2 = centre + Vector2(cos(angle), sin(angle)) * radius
		_gift_ring.draw_texture_rect(GIFT_SPARKLE, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1.0, 1.0, 1.0, twinkle * fade))


## The free assist Pop is there (or gone) in this attempt: its slot shows in the
## fan, and the button keeps its dot.
func on_level_assist_changed(available: bool) -> void:
	_assist_available = available
	if not is_node_ready():
		return
	_refresh_owns()
	if _fan_open:
		_assist_slot.visible = available
		_set_fan(_fan_progress)


## The assist Pop was armed (or disarmed) in the game; the slot lifts like a Pop.
func on_assist_armed_changed(armed: bool) -> void:
	_assist_armed = armed
	if not armed:
		_set_targets([])
	if is_node_ready():
		_sync_state()


## True while the assist slot is in the open fan.
func assist_slot_visible() -> bool:
	return _assist_slot.visible


func assist_available() -> bool:
	return _assist_available


# Read-outs for the tests and the wiring Task.

func best_pill_visible() -> bool:
	return _best_panel.visible


func goal_pill_visible() -> bool:
	return _goal_panel.visible


func goal_pill_rect() -> Rect2:
	return _goal_panel.get_global_rect()


func best_pill_rect() -> Rect2:
	return _best_panel.get_global_rect()


func goal_text() -> String:
	return _goal_label.text if _goal_label.visible else ""


## The Score bar's or the Survive ring's fraction (0 for Make).
func goal_fraction() -> float:
	if _goal_type == GOAL_SCORE:
		return _goal_bar.fraction
	if _goal_type == GOAL_SURVIVE:
		return _goal_ring.fraction
	return 0.0


## Make: the creature is lit with a check.
func goal_made() -> bool:
	return _goal_creature.visible and _goal_check.visible


func goal_creature_size() -> int:
	return _goal_creature.shown_size if _goal_creature.visible else 0


func drops_chip_visible() -> bool:
	return _drops_chip.is_visible_in_tree()


func drops_chip_rect() -> Rect2:
	return _drops_chip.get_global_rect()


func drops_text() -> String:
	return _drops_label.text


func drops_amber() -> bool:
	return _chip_amber()


## The drops part's plate: `hud_chip_amber` while amber, null (no plate) otherwise.
func drops_plate() -> Texture2D:
	var style: StyleBoxTexture = _drops_chip.get_theme_stylebox("panel") as StyleBoxTexture
	return style.texture if style != null else null


## The end window's ring: how full it is, and whether it shows.
func drops_ring_fraction() -> float:
	return _drops_ring.fraction


func drops_ring_visible() -> bool:
	return _end_window_shown()
