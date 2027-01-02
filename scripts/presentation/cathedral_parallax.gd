class_name CathedralParallax
extends Node2D

## Parallax cinematográfico de la Catedral. Cubre el encuadre en horizontal y vertical.

const FAR_PATH: String = "res://assets/environment/cathedral_v020/parallax/far_abyss.png"
const MID_PATH: String = "res://assets/environment/cathedral_v020/parallax/mid_arches.png"
const NEAR_PATH: String = "res://assets/environment/cathedral_v020/parallax/near_infestation.png"
const SOUL_PATH: String = "res://assets/environment/cathedral_v020/props/chained_soul.png"

const FAR_SCROLL: float = 0.15
const MID_SCROLL: float = 0.40
const SOUL_SCROLL: float = 0.70
const NEAR_SCROLL: float = 1.25

const VIEW_SIZE: Vector2 = Vector2(640, 360)
const CAM_TRAVEL: Vector2 = Vector2(640, 96)
const COVER_MARGIN: float = 24.0
const SWING_DEG: float = 7.0

var _camera: Camera2D
var _layers: Array[Dictionary] = []
var _souls: Array[Dictionary] = []
var _soul_root: Node2D
var _fog: CPUParticles2D
var _ash: CPUParticles2D
var _time: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	_build_layers()
	_build_souls()
	_build_fog()
	_build_ash()
	set_process(true)


func bind_camera(camera: Camera2D) -> void:
	_camera = camera
	_sync_layers()


func _process(delta: float) -> void:
	_time += delta
	_sync_layers()
	_swing_souls()
	_follow_particles()


func _build_layers() -> void:
	_add_layer("FarAbyss", FAR_PATH, FAR_SCROLL, -40)
	_add_layer("MidArches", MID_PATH, MID_SCROLL, -30)
	_soul_root = Node2D.new()
	_soul_root.name = "ChainedSouls"
	_soul_root.z_as_relative = false
	_soul_root.z_index = -18
	_soul_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_soul_root)
	_layers.append({"node": _soul_root, "scroll": SOUL_SCROLL, "size": Vector2.ZERO})
	_add_layer("NearInfestation", NEAR_PATH, NEAR_SCROLL, 12)


func _add_layer(node_name: String, path: String, scroll: float, z: int) -> void:
	var texture: Texture2D = _load_texture(path)
	if texture == null:
		push_error("No se pudo cargar %s" % path)
		return
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.z_as_relative = false
	sprite.z_index = z
	var tex_size := Vector2(float(texture.get_width()), float(texture.get_height()))
	var scale_factor: float = _cover_scale(tex_size, scroll)
	sprite.scale = Vector2(scale_factor, scale_factor)
	add_child(sprite)
	_layers.append({"node": sprite, "scroll": scroll, "size": tex_size * scale_factor})


func _cover_scale(tex_size: Vector2, scroll: float) -> float:
	var need := VIEW_SIZE + CAM_TRAVEL * scroll * 2.0 + Vector2(COVER_MARGIN, COVER_MARGIN)
	return maxf(need.x / maxf(tex_size.x, 1.0), need.y / maxf(tex_size.y, 1.0))


func _build_souls() -> void:
	var texture: Texture2D = _load_texture(SOUL_PATH)
	if texture == null or _soul_root == null:
		push_error("No se pudo cargar %s" % SOUL_PATH)
		return
	var anchors: Array[Vector2] = [
		Vector2(160, 18), Vector2(390, 8), Vector2(640, 22), Vector2(900, 12), Vector2(1140, 16),
	]
	var periods: Array[float] = [3.1, 4.4, 3.6, 5.0, 4.0]
	var phases: Array[float] = [0.2, 1.1, 2.0, 0.7, 1.6]
	var soul_scale: float = 118.0 / float(texture.get_height())
	for i in range(anchors.size()):
		var pivot := Node2D.new()
		pivot.name = "SoulPivot%d" % i
		pivot.position = anchors[i]
		pivot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(soul_scale, soul_scale)
		sprite.offset = Vector2(-float(texture.get_width()) * 0.5, 0.0)
		pivot.add_child(sprite)
		_soul_root.add_child(pivot)
		_souls.append({"pivot": pivot, "period": periods[i], "phase": phases[i]})


func _build_fog() -> void:
	_fog = CPUParticles2D.new()
	_fog.name = "RedFog"
	_fog.z_as_relative = false
	_fog.z_index = -12
	_fog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fog.texture = _dot_texture(Color(0.72, 0.16, 0.18, 0.22))
	_fog.amount = 18
	_fog.lifetime = 7.5
	_fog.preprocess = 4.0
	_fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fog.emission_rect_extents = Vector2(340, 150)
	_fog.direction = Vector2(1, -0.05)
	_fog.spread = 18.0
	_fog.gravity = Vector2(0, -2)
	_fog.initial_velocity_min = 4.0
	_fog.initial_velocity_max = 10.0
	_fog.scale_amount_min = 18.0
	_fog.scale_amount_max = 34.0
	_fog.color = Color(0.62, 0.12, 0.16, 0.28)
	add_child(_fog)


func _build_ash() -> void:
	_ash = CPUParticles2D.new()
	_ash.name = "SubtleAsh"
	_ash.z_as_relative = false
	_ash.z_index = 8
	_ash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ash.texture = _dot_texture(Color(0.55, 0.42, 0.4, 0.7))
	_ash.amount = 22
	_ash.lifetime = 6.0
	_ash.preprocess = 3.0
	_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ash.emission_rect_extents = Vector2(340, 20)
	_ash.direction = Vector2(0.15, 1)
	_ash.spread = 12.0
	_ash.gravity = Vector2(0, 8)
	_ash.initial_velocity_min = 6.0
	_ash.initial_velocity_max = 14.0
	_ash.scale_amount_min = 1.0
	_ash.scale_amount_max = 2.0
	_ash.color = Color(0.7, 0.55, 0.5, 0.45)
	add_child(_ash)


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var imported: Texture2D = load(path) as Texture2D
		if imported != null:
			return imported
	var image := Image.new()
	var err: Error = image.load(path)
	if err != OK:
		return null
	return ImageTexture.create_from_image(image)


func _dot_texture(color: Color) -> ImageTexture:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


func _sync_layers() -> void:
	var cam_tl: Vector2 = _camera_top_left()
	for layer: Dictionary in _layers:
		var node: Node2D = layer["node"]
		var scroll: float = float(layer["scroll"])
		var size: Vector2 = layer["size"]
		var pos := Vector2(
			cam_tl.x * (1.0 - scroll),
			cam_tl.y * (1.0 - scroll)
		)
		if size != Vector2.ZERO:
			pos += (VIEW_SIZE - size) * 0.5
			pos = _clamp_cover(pos, cam_tl, size)
		node.global_position = pos


func _clamp_cover(pos: Vector2, cam_tl: Vector2, size: Vector2) -> Vector2:
	var min_pos := cam_tl + VIEW_SIZE - size
	var max_pos := cam_tl
	return Vector2(
		clampf(pos.x, min_pos.x, max_pos.x),
		clampf(pos.y, min_pos.y, max_pos.y)
	)


func _swing_souls() -> void:
	for soul: Dictionary in _souls:
		var pivot: Node2D = soul["pivot"]
		var period: float = float(soul["period"])
		var phase: float = float(soul["phase"])
		pivot.rotation = deg_to_rad(SWING_DEG) * sin((_time / period) * TAU + phase)


func _follow_particles() -> void:
	var center: Vector2 = _camera_top_left() + VIEW_SIZE * 0.5
	if _fog != null:
		_fog.global_position = center + Vector2(0, 40)
	if _ash != null:
		_ash.global_position = center + Vector2(0, -150)


func _camera_top_left() -> Vector2:
	if _camera == null or not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_2d()
	if _camera == null:
		return Vector2.ZERO
	var zoom: Vector2 = _camera.zoom
	var half := Vector2(
		VIEW_SIZE.x * 0.5 / maxf(zoom.x, 0.001),
		VIEW_SIZE.y * 0.5 / maxf(zoom.y, 0.001)
	)
	return _camera.get_screen_center_position() - half
