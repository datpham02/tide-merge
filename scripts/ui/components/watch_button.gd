class_name WatchButton
extends Button
## The rewarded-ad button (m4-design.md 6.1, 6.3; 13.2 item 7): the glass plate
## in the gold outline, the ad icon, "Watch:" and the reward in one line, and
## the reward's picture. It is 136 px tall, never taller than a secondary
## button, and never the primary gold.
##
## A screen calls `begin()` when it opens and `end()` when it closes. Between
## the two the button asks `AdOffers.can_offer` every frame:
## - It is drawn only while an offer is possible. One that becomes possible
##   later is drawn only within `ad_late_show_s` of the screen being fully
##   shown (its entry, UiMotion.POP_TIME); after that it stays hidden for the
##   life of the screen. Its place is simply empty when it is not drawn.
## - Once drawn it is dimmed and not tappable for `ad_button_arm_delay_s` after
##   the screen was fully shown (and at least that long after it appeared),
##   then brightens over BRIGHTEN_S. Taps in that time start nothing.
## - Once drawn it is never removed while the screen is up: if the ad goes away
##   (expired) or an ad is running, it is dimmed and disabled.
## A tap calls `AdOffers.watch` (the only path to an ad, AC-27). A granted
## reward emits `rewarded`; an ad closed early or failed leaves the button as
## it was, with no second arm delay.

## Known once per `begin()`: drawn at once or within the late window (true), or
## the window ended with nothing drawn (false).
signal offer_settled(drawn: bool)
## A Watch tap started the ad of this button.
signal watch_started(placement: String)
## The ad of this button closed with its reward (the counters are saved).
signal rewarded(placement: String)

const HEIGHT_PX: float = 136.0
const DIM_ALPHA: float = 0.45
const BRIGHTEN_S: float = 0.15
const REWARD_ICONS: Dictionary = {
	AdService.PLACEMENT_REVIVE: "res://assets/ui/art/m4/revive.png",
	AdService.PLACEMENT_EXTRA_DROPS: "res://assets/ui/art/m4/plus5_drops.png",
	AdService.PLACEMENT_CHEST: "res://assets/ui/art/m4/chest.png",
}

@export var placement: String = AdService.PLACEMENT_REVIVE
## False where the row already shows the reward's picture (the Shop's chest
## strip): the button then has no picture of its own and a narrower plate.
@export var show_reward_icon: bool = true

## Null: `AdOffers.shared()`.
var offers: AdOffers = null
## Returns the context dictionary of `AdOffers` for this placement (the game's
## or attempt's state). Unset: `{}` (enough for the chest).
var context_source: Callable = Callable()
## Seconds of the screen's entry; the arm delay and the late window count from
## its end.
var entry_s: float = UiMotion.POP_TIME

var _balance: Balance = null
var _active: bool = false
var _drawn: bool = false
var _settled: bool = false
var _armed: bool = false
var _elapsed: float = 0.0
var _arm_at: float = 0.0
var _mine: bool = false
var _tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pressed.connect(_on_pressed)
	_apply_placement()
	if not _active:
		visible = false


func set_placement(new_placement: String) -> void:
	placement = new_placement
	_apply_placement()


func _apply_placement() -> void:
	if _balance == null:
		_balance = Balance.load_default()
	text = label_for(placement, _balance)
	var reward_icon: TextureRect = get_node_or_null("RewardIcon") as TextureRect
	if reward_icon != null and REWARD_ICONS.has(placement):
		reward_icon.texture = load(str(REWARD_ICONS[placement])) as Texture2D
	if reward_icon != null:
		reward_icon.visible = show_reward_icon
	if not show_reward_icon:
		for style_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var plate: StyleBox = get_theme_stylebox(style_name)
			if plate == null:
				continue
			var narrow: StyleBox = plate.duplicate() as StyleBox
			narrow.content_margin_right = narrow.content_margin_left
			add_theme_stylebox_override(style_name, narrow)


## "Watch: Revive", "Watch: +5 drops", "Watch: +40 coins" (6.1), numbers from the data.
static func label_for(ad_placement: String, tunables: Balance) -> String:
	match ad_placement:
		AdService.PLACEMENT_REVIVE:
			return "Watch: Revive"
		AdService.PLACEMENT_EXTRA_DROPS:
			return "Watch: +%d drops" % tunables.get_int("extra_drops_amount")
		AdService.PLACEMENT_CHEST:
			return "Watch: +%d coins" % tunables.get_int("chest_coins")
	return "Watch"


func ad_offers() -> AdOffers:
	return offers if offers != null else AdOffers.shared()


func context() -> Dictionary:
	if context_source.is_valid():
		var value: Variant = context_source.call()
		if value is Dictionary:
			return value
	return {}


## The screen opened: the late window and the arm delay start now.
func begin() -> void:
	_kill_tween()
	_active = true
	_drawn = false
	_settled = false
	_armed = false
	_mine = false
	_elapsed = 0.0
	visible = false
	disabled = true
	var bus: AdOffers = ad_offers()
	if not bus.reward_granted.is_connected(_on_reward_granted):
		bus.reward_granted.connect(_on_reward_granted)
	if not bus.watch_ended.is_connected(_on_watch_ended):
		bus.watch_ended.connect(_on_watch_ended)
	_check()


## The screen closed: the button is hidden and asks nothing more.
func end() -> void:
	_kill_tween()
	var was_active: bool = _active
	_active = false
	visible = false
	disabled = true
	if was_active and not _settled:
		_settle(false)
	var bus: AdOffers = ad_offers()
	if bus.reward_granted.is_connected(_on_reward_granted):
		bus.reward_granted.disconnect(_on_reward_granted)
	if bus.watch_ended.is_connected(_on_watch_ended):
		bus.watch_ended.disconnect(_on_watch_ended)


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	_check()


func _check() -> void:
	var bus: AdOffers = ad_offers()
	var ctx: Dictionary = context()
	var late_end: float = entry_s + _balance.get_float("ad_late_show_s")
	if not _drawn:
		if _elapsed <= late_end and bus.can_offer(placement, ctx):
			_show_offer()
		elif _elapsed > late_end:
			_settle(false)
		return
	if not _armed and _elapsed >= _arm_at:
		_armed = true
		_kill_tween()
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, BRIGHTEN_S)
	var usable: bool = _armed and not bus.is_watching() and bus.can_offer(placement, ctx)
	disabled = not usable
	if _armed and (_tween == null or not _tween.is_valid()):
		modulate.a = 1.0 if usable else DIM_ALPHA


func _show_offer() -> void:
	_drawn = true
	visible = true
	disabled = true
	modulate.a = DIM_ALPHA
	var delay: float = _balance.get_float("ad_button_arm_delay_s")
	_arm_at = maxf(entry_s + delay, _elapsed + delay)
	ad_offers().note_offer(placement)
	_settle(true)


func _settle(drawn: bool) -> void:
	if _settled:
		return
	_settled = true
	offer_settled.emit(drawn)


func _on_pressed() -> void:
	if not _active or not _drawn or not _armed or disabled:
		return
	if ad_offers().watch(placement, context()):
		_mine = true
		disabled = true
		modulate.a = DIM_ALPHA
		watch_started.emit(placement)


func _on_reward_granted(granted: String) -> void:
	if not _mine or granted != placement:
		return
	_mine = false
	rewarded.emit(placement)


func _on_watch_ended(ended: String, was_rewarded: bool) -> void:
	if _mine and ended == placement and not was_rewarded:
		_mine = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


# --- Queries (tests, QA) -------------------------------------------------------

## Drawn on this screen (visible), armed or not.
func is_drawn() -> bool:
	return _drawn and visible


## Drawn, armed and tappable now.
func is_tappable() -> bool:
	return is_drawn() and _armed and not disabled


func is_armed() -> bool:
	return _armed


func is_settled() -> bool:
	return _settled
