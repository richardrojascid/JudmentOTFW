class_name EnemyLighting
extends RefCounted

## Material de legibilidad compartido por tipo de enemigo.

const SHADER: String = "res://assets/characters/enemies/shaders/enemy_light.gdshader"
const MIN_AMBIENT: Vector3 = Vector3(0.92, 0.88, 0.95)
const LIGHT_GAIN: float = 0.25

static var _materials: Dictionary = {}
static var _ambient: Color = Color.WHITE
static var _frame: int = -1


## Nivel ambiental efectivo que recibe un enemigo bajo el tinte de la escena.
static func effective_ambient(scene: Color) -> Color:
	return Color(maxf(scene.r, MIN_AMBIENT.x), maxf(scene.g, MIN_AMBIENT.y), maxf(scene.b, MIN_AMBIENT.z))


static func apply(sprite: Sprite2D, kind: String, boss: bool = false) -> void:
	if sprite == null or not ResourceLoader.exists(SHADER):
		return
	if not _materials.has(kind):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = load(SHADER)
		mat.set_shader_parameter("min_ambient", MIN_AMBIENT)
		mat.set_shader_parameter("light_gain", LIGHT_GAIN)
		# Borde de algo más de un píxel de mundo, sea cual sea la escala del atlas.
		mat.set_shader_parameter("rim_texels", 1.5 / maxf(absf(sprite.scale.x), 0.05))
		if boss:
			mat.set_shader_parameter("rim_color", Color(1.0, 0.62, 0.55, 0.45))
		mat.set_shader_parameter("scene_ambient", Vector3(_ambient.r, _ambient.g, _ambient.b))
		_materials[kind] = mat
	sprite.material = _materials[kind]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func sync(tree: SceneTree) -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _frame or tree == null:
		return
	_frame = frame
	var ambient: Color = Color.WHITE
	var node: CanvasModulate = tree.get_first_node_in_group("scene_canvas_modulate") as CanvasModulate
	if node != null and node.is_visible_in_tree():
		ambient = node.color
	if ambient.is_equal_approx(_ambient):
		return
	_ambient = ambient
	for mat: ShaderMaterial in _materials.values():
		mat.set_shader_parameter("scene_ambient", Vector3(ambient.r, ambient.g, ambient.b))
