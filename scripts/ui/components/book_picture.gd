class_name BookPicture
extends Control
## One creature of the Ocean Book in its bubble, centred in this Control: the
## list card, the page, the toast. Unlocked: the layers of the pieces in the pool
## (bubble back, base, bubble front, open eyes), still, no blink. Locked
## (`silhouette`): the same bubble with the base picture as a flat navy shape
## (style sheet 20.6: a shader that sets RGB to navy and keeps the alpha, so the
## outline is not darker than the body) and no eyes. It takes no touches.

## Navy `#2B2D42` (`UiTokens.NAVY`) with the base picture's own alpha.
const SILHOUETTE_CODE: String = """shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.168627, 0.176471, 0.258824, 1.0);
void fragment() {
	vec4 base = texture(TEXTURE, UV);
	COLOR = vec4(tint.rgb, base.a);
}
"""

static var _silhouette_shader: Shader = null

var shown_size: int = 0
var silhouette: bool = false
var radius_px: float = 0.0

var _root: Node2D = null
var _base: Sprite2D = null
var _eyes: Sprite2D = null
var _has_textures: bool = false
var _creature_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_recentre)


## `creature_size` is 1..11; 0 clears the view.
func show_creature(creature_size: int, balance: Balance, textures: CreatureTextures, radius: float, as_silhouette: bool = false) -> void:
	if _root != null:
		remove_child(_root)
		_root.queue_free()
		_root = null
	_base = null
	_eyes = null
	shown_size = 0
	silhouette = as_silhouette
	radius_px = radius
	_has_textures = false
	queue_redraw()
	if creature_size < 1 or balance == null or creature_size > balance.max_size():
		return
	shown_size = creature_size
	_creature_id = balance.creature_id(creature_size)
	_root = Node2D.new()
	_root.name = "Layers"
	add_child(_root)
	var sprite_scale: float = CreatureTextures.scale_for_radius(radius)
	_layer("BubbleBack", textures.get_layer(_creature_id, CreatureTextures.LAYER_BUBBLE_BACK), sprite_scale)
	_base = _layer("Base", textures.get_layer(_creature_id, CreatureTextures.LAYER_BASE), sprite_scale)
	_layer("BubbleFront", textures.get_layer(_creature_id, CreatureTextures.LAYER_BUBBLE_FRONT), sprite_scale)
	if not as_silhouette:
		_eyes = _layer("Eyes", textures.get_layer(_creature_id, CreatureTextures.LAYER_EYES_OPEN), sprite_scale)
	elif _base.texture != null:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _shader()
		material.set_shader_parameter("tint", UiTokens.NAVY)
		_base.material = material
	_has_textures = _base.texture != null
	_recentre()


static func _shader() -> Shader:
	if _silhouette_shader == null:
		_silhouette_shader = Shader.new()
		_silhouette_shader.code = SILHOUETTE_CODE
	return _silhouette_shader


func _layer(layer_name: String, texture: Texture2D, sprite_scale: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = layer_name
	sprite.texture = texture
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.visible = texture != null
	_root.add_child(sprite)
	return sprite


func _recentre() -> void:
	if _root != null:
		_root.position = size * 0.5
	queue_redraw()


## The flat circle shown only while the art files are missing.
func _draw() -> void:
	if shown_size == 0 or _has_textures:
		return
	var colour: Color = UiTokens.NAVY if silhouette else PieceVisual.PLACEHOLDER_COLOURS.get(_creature_id, Color.WHITE)
	var middle: Vector2 = size * 0.5
	draw_circle(middle, radius_px, colour, true, -1.0, true)
	draw_arc(middle, radius_px - 2.0, 0.0, TAU, 96, UiTokens.NAVY, 4.0, true)


## True when the base picture is the flat navy shape.
func is_silhouette() -> bool:
	return shown_size > 0 and silhouette


## The base picture's tint colour while it is a silhouette (transparent otherwise).
func silhouette_colour() -> Color:
	if _base == null or not (_base.material is ShaderMaterial):
		return Color(0.0, 0.0, 0.0, 0.0)
	return (_base.material as ShaderMaterial).get_shader_parameter("tint") as Color


## True when the open eyes are drawn (never on a silhouette).
func eyes_shown() -> bool:
	return _eyes != null and _eyes.visible


func base_sprite() -> Sprite2D:
	return _base


## The layer node (for tests): a Node2D that holds the sprites.
func layers() -> Node2D:
	return _root
