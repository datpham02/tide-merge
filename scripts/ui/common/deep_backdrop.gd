class_name DeepBackdrop
extends Control
## Home's deep water behind a screen (phase2-design.md 5; home-design.md 2.5, 7): the
## far backdrop covering the whole screen (never stretched), the light rays drifting as
## on Home, and the seabed at the bottom (under the gesture bar, behind the screen's
## bottom bar). No reefs, no bubbles, no creatures. Every layer is a TextureRect with
## its texture; nothing draws or redraws. The rays move with two looping tweens that
## run only while the backdrop is on screen and Reduce Motion is off; they are killed
## when it is hidden. Used by My Aquarium and the Ocean Book. It ignores the mouse.

const FAR: Texture2D = preload("res://assets/ui/art/home/home_backdrop_far.png")
const RAYS: Texture2D = preload("res://assets/ui/art/home/home_rays.png")
const SEABED: Texture2D = preload("res://assets/ui/art/home/home_seabed.png")

## Reduce Motion: the rays stand still. Set it before the screen shows.
var reduce_motion: bool = false

var _far: TextureRect = null
var _rays: TextureRect = null
var _seabed: TextureRect = null
var _ray_base_x: float = 0.0
var _ray_shift: float = 0.0
var _drift: Tween = null
var _breath: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_far = _layer("Far", FAR)
	_far.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_rays = _layer("Rays", RAYS)
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_rays.material = add
	_rays.modulate.a = UiTokens.HOME_RAYS_ALPHA_MAX
	_seabed = _layer("Seabed", SEABED)
	resized.connect(_place)
	visibility_changed.connect(_update_motion)


func _layer(layer_name: String, texture: Texture2D) -> TextureRect:
	var layer: TextureRect = TextureRect.new()
	layer.name = layer_name
	layer.texture = texture
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(layer)
	return layer


func _ready() -> void:
	_place()
	_update_motion()


## The layers at this control's size: the far picture covers it, the rays are centred
## at Home's size, the seabed sits on the bottom edge at Home's size.
func _place() -> void:
	_far.position = Vector2.ZERO
	_far.size = size
	_ray_base_x = (size.x - HomeDecor.RAYS_SIZE.x) * 0.5
	_rays.size = HomeDecor.RAYS_SIZE
	_rays.position = Vector2(_ray_base_x + _ray_shift, 0.0)
	var sand: float = float(UiTokens.HOME_SEABED_MAX)
	_seabed.size = Vector2(HomeDecor.SEABED_WIDTH, sand)
	_seabed.position = Vector2((size.x - HomeDecor.SEABED_WIDTH) * 0.5, size.y - sand)


## Starts or stops the rays for the backdrop's visibility and `reduce_motion`.
func _update_motion() -> void:
	if is_visible_in_tree() and not reduce_motion:
		start_motion()
	else:
		stop_motion()


## The rays drift +/- 24 px over 9 s and their alpha moves 0.55 to 0.80 over 6 s (Home 7).
func start_motion() -> void:
	if is_moving():
		return
	stop_motion()
	var drift_quarter: float = UiTokens.HOME_RAYS_DRIFT_S * 0.25
	var px: float = UiTokens.HOME_RAYS_DRIFT_PX
	_drift = create_tween().set_loops()
	_drift.tween_method(_set_ray_shift, 0.0, px, drift_quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_drift.tween_method(_set_ray_shift, px, -px, drift_quarter * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_drift.tween_method(_set_ray_shift, -px, 0.0, drift_quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = UiTokens.HOME_RAYS_ALPHA_S * 0.5
	_breath = create_tween().set_loops()
	_breath.tween_property(_rays, "modulate:a", UiTokens.HOME_RAYS_ALPHA_MIN, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breath.tween_property(_rays, "modulate:a", UiTokens.HOME_RAYS_ALPHA_MAX, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func stop_motion() -> void:
	for tween: Tween in [_drift, _breath]:
		if tween != null and tween.is_valid():
			tween.kill()
	_drift = null
	_breath = null
	_set_ray_shift(0.0)
	_rays.modulate.a = UiTokens.HOME_RAYS_ALPHA_MAX


## Applies `reduce_motion` now (the screen calls it on opening).
func set_reduce_motion(on: bool) -> void:
	reduce_motion = on
	_update_motion()


## True while the rays' tweens run.
func is_moving() -> bool:
	return _drift != null and _drift.is_valid()


## The looping tweens (for the hidden-screen checks).
func looping_tweens() -> Array[Tween]:
	var tweens: Array[Tween] = []
	for tween: Tween in [_drift, _breath]:
		if tween != null:
			tweens.append(tween)
	return tweens


func far() -> TextureRect:
	return _far


func rays() -> TextureRect:
	return _rays


func seabed() -> TextureRect:
	return _seabed


func _set_ray_shift(shift: float) -> void:
	_ray_shift = shift
	_rays.position.x = _ray_base_x + shift
