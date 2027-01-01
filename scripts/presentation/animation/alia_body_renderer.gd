class_name AliaBodyRenderer
extends Node2D

## Dibuja la pose de ALIA con filtrado de calidad y movimiento secundario por regiones.
## Cuelga de BodySprite, que conserva textura, pivote y orientación.

const ROOT: String = "res://assets/characters/alia/derived_v017/"
const SHADER_PATH: String = "res://assets/characters/alia/shaders/alia_body.gdshader"
## Tope de desplazamiento visible en px lógicos, para no estirar la imagen.
const MAX_SHIFT: float = 4.5
const LIGHT_GAIN: float = 0.7
const EXTRA_PATH: String = "res://assets/characters/alia/derived_v018/rig_v018.json"
## Realce suave del detalle interior.
const SHARPEN: float = 0.5

static var _rig: Dictionary = {}
static var _extra: Dictionary = {}
static var _textures: Dictionary = {}
static var _atlas_image: Image
static var _quad: ImageTexture
static var _shader: Shader

var pose: String = ""
var pose_stamp: String = ""
var facing: float = 1.0
var active: bool = false
var head_offset: Vector2 = Vector2.ZERO
var posture: Vector2 = Vector2.ZERO
var extra_spread: float = 0.0
var last_params: Dictionary = {}
## Aportes del giro y del paso, en px lógicos de la pose (x hacia delante).
var turn_head: Vector2 = Vector2.ZERO
var turn_torso: Vector2 = Vector2.ZERO
var turn_wings: float = 0.0
var _chest_region: Vector4 = Vector4(0, 0, 1, 1)
var _chest_gain: float = 0.0

var _mat: ShaderMaterial
var _size: Vector2 = Vector2.ZERO
var _pad: float = 32.0
var _body: Sprite2D


static func rig_data() -> Dictionary:
	if _rig.is_empty() and FileAccess.file_exists(ROOT + "rig.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "rig.json"))
		if parsed is Dictionary:
			_rig = parsed
	return _rig


static func entry(pose_name: String) -> Dictionary:
	var poses: Dictionary = rig_data().get("poses", {})
	return poses.get(pose_name, {})


static func extra_data() -> Dictionary:
	if _extra.is_empty() and FileAccess.file_exists(EXTRA_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EXTRA_PATH))
		if parsed is Dictionary:
			_extra = parsed
	return _extra


static func extra(pose_name: String) -> Dictionary:
	var poses: Dictionary = extra_data().get("poses", {})
	return poses.get(pose_name, {})


static func chest_region(pose_name: String) -> Vector4:
	var c: Array = extra(pose_name).get("chest", [0, 0, 1, 1])
	return Vector4(float(c[0]), float(c[1]), float(c[2]), float(c[3]))


## Mismo peso que calcula el shader para un texel de la pose.
static func chest_weight(pose_name: String, texel: Vector2) -> float:
	if extra(pose_name).is_empty():
		return 0.0
	var r: Vector4 = chest_region(pose_name)
	var dist: float = ((texel - Vector2(r.x, r.y)) / Vector2(r.z, r.w)).length()
	if dist >= 1.0:
		return 0.0
	return 1.0 - smoothstep(float(extra_data().get("chest_core", 0.4)), 1.0, dist)


## Pasa un texel de la pose a px lógicos respecto a los pies.
static func to_world(pose_name: String, point: Array, side: float = 1.0) -> Vector2:
	var info: Dictionary = AliaAnimationLibrary.pose_data(pose_name)
	if info.is_empty() or point.size() < 2:
		return Vector2.ZERO
	var region: Array = info["region"]
	var pivot: Array = info["pivot"]
	var local: Vector2 = Vector2(float(point[0]) - (float(pivot[0]) - float(region[0])), float(point[1]) - (float(pivot[1]) - float(region[1]))) * VisualRecoveryCatalog.alia_scale()
	return Vector2(local.x * (-1.0 if side < 0.0 else 1.0), local.y)


## Desplazamiento en texels que el último fotograma aplicó a un punto del tronco.
func displacement_at(texel: Vector2) -> Vector2:
	var hip: Array = entry(pose).get("hip", [0, 0])
	var torso: Vector2 = last_params.get("torso", Vector2.ZERO)
	var chest: Vector2 = last_params.get("chest", Vector2.ZERO)
	return torso * smoothstep(0.0, 70.0, float(hip[1]) - texel.y) + chest * chest_weight(pose, texel)


static func available() -> bool:
	return not rig_data().is_empty() and ResourceLoader.exists(SHADER_PATH)


## Copia por pose con mipmaps. El PNG original no se toca.
static func clear_texture_cache() -> void:
	_textures.clear()
	_classic.clear()


static func pose_textures(pose_name: String) -> Array:
	var cache_key := "%s:%s" % [AliaAnimationLibrary.loadout_stamp(), pose_name]
	if _textures.has(cache_key):
		return _textures[cache_key]
	var info: Dictionary = entry(pose_name)
	if info.is_empty():
		return []
	var image: Image
	var variant: Texture2D = AliaAnimationLibrary.variant_texture(pose_name)
	var clean: Texture2D = AliaAnimationLibrary.clean_texture(pose_name)
	if variant != null:
		image = variant.get_image()
	elif clean != null:
		image = clean.get_image()
	else:
		if _atlas_image == null:
			_atlas_image = VisualRecoveryCatalog.alia_atlas().get_image()
			if _atlas_image == null:
				return []
			if _atlas_image.is_compressed():
				_atlas_image.decompress()
		var r: Array = AliaAnimationLibrary.pose_data(pose_name).get("region", [])
		image = _atlas_image.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	if image == null:
		return []
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var pair: Array = [ImageTexture.create_from_image(image), load(str(info["mask"])), Vector2(image.get_size())]
	_textures[cache_key] = pair
	return pair


static var _classic: Dictionary = {}


## Simula el muestreo clásico a 640x360 para comparar antes y después en la misma ventana.
static func classic_texture(pose_name: String) -> Texture2D:
	var cache_key := "%s:%s" % [AliaAnimationLibrary.loadout_stamp(), pose_name]
	if _classic.has(cache_key):
		return _classic[cache_key]
	var pair: Array = pose_textures(pose_name)
	if pair.is_empty():
		return null
	var image: Image = (pair[0] as Texture2D).get_image()
	image.clear_mipmaps()
	var s: float = VisualRecoveryCatalog.alia_scale()
	image.resize(maxi(1, roundi(image.get_width() * s)), maxi(1, roundi(image.get_height() * s)), Image.INTERPOLATE_NEAREST)
	_classic[cache_key] = ImageTexture.create_from_image(image)
	return _classic[cache_key]


static func warm_up() -> void:
	var poses: Dictionary = rig_data().get("poses", {})
	for pose_name: String in poses.keys():
		pose_textures(pose_name)
	_atlas_image = null


func setup(body: Sprite2D) -> void:
	_body = body
	if _shader == null:
		_shader = load(SHADER_PATH) as Shader
		var white: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		_quad = ImageTexture.create_from_image(white)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_pad = float(rig_data().get("pad", 32))
	_mat.set_shader_parameter("pad", _pad)
	_mat.set_shader_parameter("light_gain", LIGHT_GAIN)
	_mat.set_shader_parameter("chest_core", float(extra_data().get("chest_core", 0.4)))
	_mat.set_shader_parameter("sharpen", SHARPEN)
	material = _mat
	visible = false


func set_active(value: bool) -> void:
	active = value
	visible = value
	if _body != null:
		_body.self_modulate.a = 0.0 if value else 1.0


## Pivote estable del ciclo: misma línea de suelo y eje del cuerpo en todos los fotogramas.
## No usa el centro ni el borde de la caja opaca de cada dibujo.
const WALK_GROUND_Y: float = 582.0
const RUN_CYCLE_PIVOT: Vector2 = Vector2(181.0, 338.0)


static func is_locomotion_pose(pose_name: String) -> bool:
	return pose_name in ["run_0", "run_1", "run_2", "run_3"] or AliaAnimationLibrary.is_run_cycle_pose(pose_name)


static func stable_pivot_local(pose_name: String) -> Vector2:
	var pose: Dictionary = AliaAnimationLibrary.pose_data(pose_name)
	var region: Array = pose.get("region", [])
	if region.size() < 4:
		return Vector2.ZERO
	if AliaAnimationLibrary.is_run_cycle_pose(pose_name):
		return RUN_CYCLE_PIVOT
	var pivot: Array = pose.get("pivot", [float(region[0]) + float(region[2]) * 0.5, WALK_GROUND_Y])
	# Conserva el eje horizontal del cuerpo y fija el suelo, sin recentrar por la caja.
	return Vector2(float(pivot[0]) - float(region[0]), WALK_GROUND_Y - float(region[1]))


static func stable_sprite_offset(pose_name: String, side: float) -> Vector2:
	var pose: Dictionary = AliaAnimationLibrary.pose_data(pose_name)
	var region: Array = pose.get("region", [])
	if region.size() < 4:
		return Vector2.ZERO
	var pivot_local: Vector2 = stable_pivot_local(pose_name)
	var offset_x: float = float(region[2]) * 0.5 - pivot_local.x
	var offset_y: float = float(region[3]) * 0.5 - pivot_local.y
	return Vector2(-offset_x if side < 0.0 else offset_x, offset_y)


func show_pose(pose_name: String, side: float) -> void:
	facing = -1.0 if side < 0.0 else 1.0
	scale = Vector2(facing, 1.0)
	if AliaAnimationLibrary.is_run_cycle_pose(pose_name):
		# La carrera se ve en el sprite, con filtro y escala intactos. El renderer
		# no superpone la pose anterior ni recentra el dibujo.
		visible = false
		if _body != null:
			_body.offset = stable_sprite_offset(pose_name, facing)
			_body.self_modulate.a = 1.0
		pose = pose_name
		pose_stamp = "%s:%s" % ["run_cycle", pose_name]
		return
	var stamp := "%s:%s" % [AliaAnimationLibrary.loadout_stamp(), pose_name]
	if stamp != pose_stamp:
		var pair: Array = pose_textures(pose_name)
		if pair.is_empty():
			return
		pose = pose_name
		pose_stamp = stamp
		_size = pair[2]
		var info: Dictionary = entry(pose_name)
		_mat.set_shader_parameter("body_tex", pair[0])
		_mat.set_shader_parameter("mask_tex", pair[1])
		_mat.set_shader_parameter("size", _size)
		_mat.set_shader_parameter("head_at", _vec(info["head"]))
		_mat.set_shader_parameter("wing_at", _vec(info["wing"]))
		_mat.set_shader_parameter("hip_at", _vec(info["hip"]))
		_chest_region = chest_region(pose_name)
		_chest_gain = float(extra(pose_name).get("chest_gain", 0.0))
		_mat.set_shader_parameter("chest_region", _chest_region)
		queue_redraw()
	if _body != null:
		if is_locomotion_pose(pose_name):
			_body.offset = stable_sprite_offset(pose_name, facing)
		position = _body.offset


func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Pasa un desplazamiento de mundo a texels de la pose sin reflejar.
func to_texels(world: Vector2, limit: float = MAX_SHIFT) -> Vector2:
	var v: Vector2 = world.limit_length(limit)
	return Vector2(v.x * facing, v.y) / VisualRecoveryCatalog.alia_scale()


func apply_motion(motion: AliaSecondaryMotion, damping_scale: float = 1.0) -> void:
	var on: bool = motion.is_active()
	var k: float = damping_scale if on else 0.0
	var texel: float = 1.0 / VisualRecoveryCatalog.alia_scale()
	var wing_gain: float = minf(motion.effective_gain() * float(motion.group_gain["wings"]), 1.5)
	var open: float = (motion.wing_open + extra_spread + turn_wings) * wing_gain
	# En combate el pecho conserva más recorrido que el resto: su región no toca la hoja.
	var chest_k: float = (maxf(k, 0.75) if on else 0.0) * _chest_gain
	var wing_world: Vector2 = motion.offset("wings")
	# En la pose el ala queda a la izquierda de su raíz: girar en positivo la sube.
	var angle: float = clampf(open * 0.11 + wing_world.y * -0.015 * k, -0.18, 0.18)
	var spread: float = clampf(open * 0.08, -0.1, 0.12)
	var flutter: float = (motion.offset("feathers").length() * 0.12 + 0.12) * minf(motion.effective_gain(), 1.5) * k
	last_params = {
		"hair_root": to_texels(motion.offset("hair") * k),
		"hair_mid": to_texels(motion.offset("hair_mid") * k),
		"hair_tip": to_texels(motion.offset("hair_tip") * k),
		"cloth": to_texels(motion.offset("cloth") * k, 3.5),
		"wing": to_texels(wing_world * 0.5 * k, 2.0),
		"torso": to_texels(motion.torso_offset() * k, 1.8) + ((posture + turn_torso) * texel if on else Vector2.ZERO),
		"head": (head_offset + turn_head) * texel if on else Vector2.ZERO,
		"chest": to_texels(motion.chest_offset() * chest_k, AliaSecondaryMotion.CHEST_HARD_LIMIT),
		"wing_angle": angle,
		"wing_spread": spread,
		"flutter": minf(flutter, 0.6) * texel,
		"clock": fmod(motion.time, 600.0),
	}
	for key: String in last_params.keys():
		_mat.set_shader_parameter(key, last_params[key])


func _draw() -> void:
	if _quad == null or _size == Vector2.ZERO:
		return
	var full: Vector2 = _size + Vector2(_pad, _pad) * 2.0
	draw_texture_rect(_quad, Rect2(-full * 0.5, full), false)
