class_name PowerUps
extends RefCounted
## The power-up tray's logic (m2-design.md sections 3.2 to 3.5): arming,
## cancelling, the arm timeout, the target rules, spending through `Economy`
## and the Wave slot's two sources. Pure logic, no nodes and no UI: the game
## (`game.gd`) applies the effects, the tray (M2-09) shows the state.
##
## The game and the tray share one instance (`shared()`), like `WaveMeter`.
##
## ## For the tray (M2-09)
##
## Methods to call:
## - `tap_slot(kind)`: a tap on a slot (`POP`, `SHRINK` or `WAVE`). It does
##   everything 3.3 lists: arm, move the arm, cancel on a second tap, the Wave
##   slot's free meter wave or its two-tap Wave now, and the shake when there
##   is nothing to use. A slot needs no logic of its own and must not play a
##   sound of its own: the game plays `ui_tap` for an arm and a cancel, and a
##   shake has no sound (9.1).
## - `handle_back() -> bool`: Android Back. True when it cancelled an arm (the
##   press is used up, 8.5); false when nothing was armed, so Back opens Pause.
## - `count(kind)`, `armed_kind`, `is_armed()`, `is_enabled()`,
##   `is_slot_enabled(kind)`, `valid_targets`: the state now, for a slot that
##   is built after the signals fired.
## - `refresh_counts()`: re-reads the owned counts (after the Shop) and emits
##   `counts_changed`. The game calls it when a game begins.
##
## Signals to bind:
## - `armed(kind)`: lift the slot and show the hint pill ("Tap a piece", or
##   "Tap again for wave" for `WAVE`).
## - `cancelled(kind, reason)`: drop the slot back and hide the pill.
## - `used(kind)`: one item was spent (already saved) and the effect applied.
## - `counts_changed(pop, shrink, wave)`: the `×n` badges (`×0` dims a slot).
## - `slot_rejected(kind)`: shake the slot (nothing owned, or nothing to sweep).
## - `target_rejected(piece)`: the tapped piece is not a valid target; the game
##   already shakes it, the tray may ignore this.
## - `valid_targets_changed(targets)`: the pool pieces that pulse their white
##   ring while Pop or Shrink is armed (empty when nothing is armed).
## - `availability_changed(enabled, wave_enabled)`: grey the tray (`enabled`
##   false: Pause, the celebration, the sink, Game Over, the menu) or only the
##   Wave slot (`wave_enabled` false while a sweep runs, 3.2).
## The meter ring of the Wave slot binds to `WaveMeter.changed` as before.

## Why an arm ended without a use. SLOT, WATER, BACK and TIMEOUT are the
## cancels the playtest log counts (`arms_cancelled`, section 12); PAUSE,
## BLOCKED (the celebration, the sink, a new game, the menu, a sweep starting
## while Wave now is armed) and MOVED (another slot took the arm, or the full
## meter's wave fired) are not counted.
enum CancelReason { SLOT, WATER, BACK, TIMEOUT, PAUSE, BLOCKED, MOVED }

const POP: String = ProgressStore.POWER_UP_POP
const SHRINK: String = ProgressStore.POWER_UP_SHRINK
const WAVE: String = ProgressStore.POWER_UP_WAVE
const NONE: String = ""
## Slot order on the tray, left to right (3.3).
const KINDS: Array[String] = [POP, SHRINK, WAVE]

## `drop_swap` pitch for Shrink (9.1: lower = smaller). Pop plays it at 1.0.
const SHRINK_CUE_PITCH: float = 0.8
## The shrunk piece's picture scales to the new size over this (3.2).
const SHRINK_VISUAL_S: float = 0.25
## An invalid target, and a slot with nothing to use, shakes this long (9.1).
const REJECT_SHAKE_S: float = 0.15

signal armed(kind: String)
signal cancelled(kind: String, reason: CancelReason)
signal used(kind: String)
signal counts_changed(pop: int, shrink: int, wave: int)
signal slot_rejected(kind: String)
signal target_rejected(piece: Piece)
signal valid_targets_changed(targets: Array[Piece])
signal availability_changed(enabled: bool, wave_enabled: bool)
## Wave now was paid for: the game starts the sweep without the meter.
signal wave_now_requested

static var _shared: PowerUps = null

var balance: Balance
## Owned counts and their save. Tests may replace it with one on a test file.
var economy: Economy
## The meter the Wave slot fires when it is full (the game's shared meter).
var meter: WaveMeter
## Returns true when a sweep would remove something now (3.3 "Nothing to
## sweep"). Set by the game; without it every sweep is allowed.
var can_sweep: Callable = Callable()

## The armed slot, or NONE.
var armed_kind: String = NONE
## Seconds of play time the current arm has lasted.
var armed_time: float = 0.0
## The pieces that pulse while Pop or Shrink is armed.
var valid_targets: Array[Piece] = []
## Counts for the playtest log (section 12), per game.
var arms_cancelled: int = 0
var pops: int = 0
var shrinks: int = 0
var waves_bought: int = 0

var _enabled: bool = false
var _sweeping: bool = false


func _init(tunables: Balance = null, owner_economy: Economy = null, wave_meter: WaveMeter = null) -> void:
	balance = tunables if tunables != null else Balance.load_default()
	economy = owner_economy
	meter = wave_meter


## The process-wide instance the game and the tray share. On first use it
## opens `user://progress.cfg` and gives the start inventory once per install
## (3.4, AC-7).
static func shared() -> PowerUps:
	if _shared == null:
		var tunables: Balance = Balance.load_default()
		var store: ProgressStore = ProgressStore.load_from(tunables)
		var economy_now: Economy = Economy.new(store, tunables)
		economy_now.grant_start_inventory()
		_shared = PowerUps.new(tunables, economy_now, WaveMeter.shared())
	return _shared


# --- State -------------------------------------------------------------------

func is_armed() -> bool:
	return armed_kind != NONE


## True when Pop or Shrink is armed (a tap in the pool picks a piece).
func is_targeting() -> bool:
	return armed_kind == POP or armed_kind == SHRINK


## The tray works (in play, not paused, not in the celebration or the sink).
func is_enabled() -> bool:
	return _enabled


## A slot can be tapped now (the Wave slot is greyed during a sweep).
func is_slot_enabled(kind: String) -> bool:
	if not _enabled:
		return false
	return kind != WAVE or not _sweeping


func count(kind: String) -> int:
	if economy == null:
		return 0
	return economy.owned(kind)


func refresh_counts() -> void:
	counts_changed.emit(count(POP), count(SHRINK), count(WAVE))


## A new game (or the menu): no arm, no sweep, the per-game log counts at 0.
func new_game() -> void:
	_disarm()
	set_sweeping(false)
	arms_cancelled = 0
	pops = 0
	shrinks = 0
	waves_bought = 0


## The game says whether the tray works now. Turning it off cancels an arm
## (3.2 and 3.5: Pause, the celebration, the sink; nothing is spent).
func set_enabled(on: bool, reason: CancelReason = CancelReason.BLOCKED) -> void:
	if not on and is_armed():
		cancel(reason)
	if on == _enabled:
		return
	_enabled = on
	_emit_availability()


## The game says whether a sweep runs (the Wave slot is greyed meanwhile).
func set_sweeping(on: bool) -> void:
	if on == _sweeping:
		return
	_sweeping = on
	if on and armed_kind == WAVE:
		cancel(CancelReason.BLOCKED)
	_emit_availability()


# --- Taps --------------------------------------------------------------------

## A tap on the slot `kind` (3.3).
func tap_slot(kind: String) -> void:
	if not KINDS.has(kind) or not is_slot_enabled(kind):
		return
	if kind == WAVE:
		_tap_wave_slot()
		return
	if armed_kind == kind:
		cancel(CancelReason.SLOT)
		return
	if count(kind) <= 0:
		slot_rejected.emit(kind)
		return
	_arm(kind)


## The Wave slot (3.3): a full meter sweeps free with one tap; otherwise the
## first tap arms Wave now and the second one sweeps and spends one. With
## nothing to sweep, or nothing owned, the slot shakes and nothing changes.
## A meter that filled while Wave now was armed gives its free wave instead.
func _tap_wave_slot() -> void:
	if meter != null and meter.is_ready():
		if not _sweep_possible():
			slot_rejected.emit(WAVE)
			return
		cancel(CancelReason.MOVED)
		meter.request_wave()
		return
	if armed_kind == WAVE:
		if not _sweep_possible():
			slot_rejected.emit(WAVE)
			return
		if not economy.use_power_up(WAVE):
			cancel(CancelReason.BLOCKED)
			return
		waves_bought += 1
		_disarm()
		wave_now_requested.emit()
		used.emit(WAVE)
		refresh_counts()
		return
	if count(WAVE) <= 0:
		slot_rejected.emit(WAVE)
		return
	_arm(WAVE)


## Android Back (8.5): cancels an arm and uses the press up.
func handle_back() -> bool:
	if not is_armed():
		return false
	cancel(CancelReason.BACK)
	return true


## Pop or Shrink is armed and `piece` was picked: spends one item (saved
## before the effect, 10.1) and ends the arm. False (nothing spent) when the
## item is not owned any more; the game applies the effect only on true.
func use_on(piece: Piece) -> bool:
	if not is_targeting() or not _enabled or piece == null:
		return false
	var kind: String = armed_kind
	if not economy.use_power_up(kind):
		cancel(CancelReason.BLOCKED)
		return false
	if kind == POP:
		pops += 1
	else:
		shrinks += 1
	_disarm()
	used.emit(kind)
	refresh_counts()
	return true


## The tapped piece is not a valid target: the slot stays armed (3.3 item 4).
func reject_target(piece: Piece) -> void:
	target_rejected.emit(piece)


## Ends the arm without a use; SLOT, WATER, BACK and TIMEOUT count for the log.
func cancel(reason: CancelReason) -> void:
	if not is_armed():
		return
	var kind: String = armed_kind
	if is_counted_cancel(reason):
		arms_cancelled += 1
	_disarm()
	cancelled.emit(kind, reason)


static func is_counted_cancel(reason: CancelReason) -> bool:
	return reason == CancelReason.SLOT or reason == CancelReason.WATER or reason == CancelReason.BACK or reason == CancelReason.TIMEOUT


## The cancels that play `ui_tap` (audio spec section 4: a second tap on the
## slot, a tap on empty water, Back).
static func plays_cancel_cue(reason: CancelReason) -> bool:
	return reason == CancelReason.SLOT or reason == CancelReason.WATER or reason == CancelReason.BACK


## Play time passes (the game steps this only in play): the arm times out
## after `powerup_arm_timeout_s`.
func step(delta: float) -> void:
	if not is_armed():
		return
	armed_time += delta
	if armed_time >= balance.get_float("powerup_arm_timeout_s"):
		cancel(CancelReason.TIMEOUT)


## The game reports the current valid targets while Pop or Shrink is armed;
## the signal fires only when the set changes.
func set_valid_targets(targets: Array[Piece]) -> void:
	if not is_targeting():
		targets = []
	if _same_pieces(targets, valid_targets):
		return
	valid_targets = targets
	valid_targets_changed.emit(valid_targets)


## Arms `kind`; an arm on another slot moves here (3.3 item 5).
func _arm(kind: String) -> void:
	cancel(CancelReason.MOVED)
	armed_kind = kind
	armed_time = 0.0
	armed.emit(kind)


func _disarm() -> void:
	armed_kind = NONE
	armed_time = 0.0
	set_valid_targets([])


func _sweep_possible() -> bool:
	return not can_sweep.is_valid() or bool(can_sweep.call())


func _emit_availability() -> void:
	availability_changed.emit(_enabled, is_slot_enabled(WAVE))


static func _same_pieces(a: Array[Piece], b: Array[Piece]) -> bool:
	if a.size() != b.size():
		return false
	for index: int in a.size():
		if a[index] != b[index]:
			return false
	return true


# --- Target rules (3.2) ------------------------------------------------------

## True when `piece` is a valid target of `kind` (3.2). Never: the waiting
## piece, a Buoy or the piece it lifts, a piece in a merge (`claimed`), a
## piece going away, a whale or a blue whale. Pop takes creatures of size 1 to
## `powerup_max_target_size`, a Pearl and a Jellyfish; Shrink takes creatures
## of size `shrink_min_size` to `powerup_max_target_size`, never a special.
static func is_valid_target(kind: String, piece: Piece, tunables: Balance, claimed: bool = false) -> bool:
	if piece == null or not is_instance_valid(piece) or piece.is_queued_for_deletion():
		return false
	if piece.is_held or piece.is_lifted or piece.is_fading or claimed or piece.buoy_target != null:
		return false
	var max_size: int = tunables.get_int("powerup_max_target_size")
	if kind == POP:
		if piece.is_special():
			return piece.is_pearl() or piece.is_jellyfish()
		return piece.size >= 1 and piece.size <= max_size
	if kind == SHRINK:
		if piece.is_special():
			return false
		return piece.size >= tunables.get_int("shrink_min_size") and piece.size <= max_size
	return false


## Target picking (3.3 item 6): among `pieces`, the one whose bubble contains
## `point`, else the one whose bubble edge is nearest within `slop_px`; at a
## tie the smaller piece wins. Null when none is close enough. `point` and the
## piece positions are in the same (pool) coordinates.
static func pick_target(pieces: Array[Piece], point: Vector2, slop_px: float) -> Piece:
	var best: Piece = null
	var best_gap: float = INF
	for piece: Piece in pieces:
		var gap: float = maxf(piece.position.distance_to(point) - piece.radius_px, 0.0)
		if gap > slop_px:
			continue
		if best == null or gap < best_gap - 0.001 or (absf(gap - best_gap) <= 0.001 and piece.radius_px < best.radius_px):
			best = piece
			best_gap = gap
	return best
