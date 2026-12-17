class_name HomeAlertBadge
extends TextureRect
## The red "!" badge of a Home button (home-design.md 6.5): 48 x 48, its centre 12 px
## inside the owner's top right corner, touch-ignoring. A gentle pulse (1.00 to 1.10 and
## back over 2.0 s, one tween) runs only while the badge is visible on screen.

const ART: Texture2D = preload("res://assets/ui/art/home/badge_alert.png")

var _pulse: Tween = null


func _ready() -> void:
	texture = ART
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	var side: float = float(UiTokens.HOME_BADGE)
	custom_minimum_size = Vector2(side, side)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	var inset: float = float(UiTokens.HOME_BADGE_INSET)
	offset_left = -inset - side * 0.5
	offset_right = -inset + side * 0.5
	offset_top = inset - side * 0.5
	offset_bottom = inset + side * 0.5
	pivot_offset = Vector2(side, side) * 0.5
	visibility_changed.connect(_update_pulse)
	_update_pulse()


## True while the pulse tween runs.
func is_pulsing() -> bool:
	return _pulse != null and _pulse.is_valid()


func _update_pulse() -> void:
	if is_visible_in_tree():
		if not is_pulsing():
			var half: float = UiTokens.HOME_BADGE_PULSE_S * 0.5
			_pulse = create_tween().set_loops()
			_pulse.tween_property(self, "scale", Vector2.ONE * UiTokens.HOME_BADGE_PULSE_PEAK, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_pulse.tween_property(self, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	if _pulse != null and _pulse.is_valid():
		_pulse.kill()
	_pulse = null
	scale = Vector2.ONE
