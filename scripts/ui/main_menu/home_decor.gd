class_name HomeDecor
extends Control
## The still art behind the Home UI (home-design.md 2.5): the far backdrop (covers the
## screen, never stretched), the light rays, the two reefs; and, in front of the
## creatures, the splash under the whale and the seabed. Every layer is a TextureRect
## with its texture: nothing here draws or redraws. The rays drift and breathe with two
## looping tweens on one node (7), started and stopped by the menu.

@export var backdrop: TextureRect
@export var rays: TextureRect
@export var reef_left: TextureRect
@export var reef_right: TextureRect
@export var splash: TextureRect
@export var seabed: TextureRect

## art_src/home/README.md: the rays are drawn x2 (720 x 900 file), the reefs 320 x 1100,
## the seabed 1440 x 220.
const RAYS_SIZE: Vector2 = Vector2(1440.0, 1800.0)
const REEF_FILE: Vector2 = Vector2(320.0, 1100.0)
const SEABED_WIDTH: float = 1440.0

var _ray_base_x: float = 0.0
var _ray_shift: float = 0.0
var _drift: Tween = null
var _breath: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rays.material = add
	rays.modulate.a = UiTokens.HOME_RAYS_ALPHA_MAX
	for layer: TextureRect in [backdrop, rays, reef_left, reef_right, splash, seabed]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED


## Places every layer for a menu of `screen` size. `best_top`, `levels_top` and
## `logo_top` are in menu coordinates.
func place(screen: Vector2, best_top: float, levels_top: float, logo_top: float) -> void:
	backdrop.position = Vector2.ZERO
	backdrop.size = screen
	_ray_base_x = (screen.x - RAYS_SIZE.x) * 0.5
	rays.size = RAYS_SIZE
	rays.position = Vector2(_ray_base_x + _ray_shift, 0.0)
	var reef_height: float = clampf(levels_top - logo_top, 0.0, float(UiTokens.HOME_REEF_MAX))
	var reef: Vector2 = Vector2(REEF_FILE.x * reef_height / REEF_FILE.y, reef_height)
	reef_left.size = reef
	reef_left.position = Vector2(0.0, levels_top - reef.y)
	reef_right.size = reef
	reef_right.position = Vector2(screen.x - reef.x, levels_top - reef.y)
	var splash_size: Vector2 = UiTokens.HOME_SPLASH
	splash.size = splash_size
	splash.position = Vector2((screen.x - splash_size.x) * 0.5, best_top - float(UiTokens.HOME_SPLASH_GAP) - splash_size.y)
	var sand: float = float(UiTokens.HOME_SEABED_MAX)
	seabed.size = Vector2(SEABED_WIDTH, sand)
	seabed.position = Vector2((screen.x - SEABED_WIDTH) * 0.5, screen.y - sand)


## The rays drift +/- 24 px over 9 s and their alpha moves 0.55 to 0.80 over 6 s.
func start_motion() -> void:
	stop_motion()
	var drift_quarter: float = UiTokens.HOME_RAYS_DRIFT_S * 0.25
	var px: float = UiTokens.HOME_RAYS_DRIFT_PX
	_drift = create_tween().set_loops()
	_drift.tween_method(_set_ray_shift, 0.0, px, drift_quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_drift.tween_method(_set_ray_shift, px, -px, drift_quarter * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_drift.tween_method(_set_ray_shift, -px, 0.0, drift_quarter).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var half: float = UiTokens.HOME_RAYS_ALPHA_S * 0.5
	_breath = create_tween().set_loops()
	_breath.tween_property(rays, "modulate:a", UiTokens.HOME_RAYS_ALPHA_MIN, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_breath.tween_property(rays, "modulate:a", UiTokens.HOME_RAYS_ALPHA_MAX, half).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func stop_motion() -> void:
	for tween: Tween in [_drift, _breath]:
		if tween != null and tween.is_valid():
			tween.kill()
	_drift = null
	_breath = null


## True while the rays' tweens run.
func is_moving() -> bool:
	return _drift != null and _drift.is_valid()


## The rays' sideways shift now (px).
func ray_shift() -> float:
	return _ray_shift


func _set_ray_shift(shift: float) -> void:
	_ray_shift = shift
	rays.position.x = _ray_base_x + shift
