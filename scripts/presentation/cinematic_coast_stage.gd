class_name CinematicCoastStage
extends DepthStage

## Costa cinematográfica V0.1.11. Conserva los cinco planos de V0.1.10 y añade
## el panorama único de la arena y partículas cercanas. El desplazamiento de cada
## plano sale siempre del mismo origen global, así que no se reinicia al cruzar sectores.

const SHADERS: String = "res://assets/environment/coast/shaders/"
const ORIGIN: Vector2 = Vector2(320, 180)
const FLOOR_Y: float = 320.0
const SKY_FACTOR: float = 0.1
const DISTANT_FACTOR: float = 0.32
const MID_FACTOR: float = 0.62
const SEA_FACTOR: float = 0.8
const FRONT_FACTOR: float = 1.25
const PANO_SCALE: float = 0.43
const PANO_POS: Vector2 = Vector2(90, -14)
const MAX_LIGHTS: int = 8
const FADED_ALPHA: float = 0.22

## Tramos del suelo: [desde, hasta, estilo].
const GROUND_RUNS: Array = [[-160.0, 400.0, "dock"], [400.0, 1040.0, "stone"], [1040.0, 1720.0, "ruin"], [1720.0, 2240.0, "arena"]]
## Aspecto de cada plataforma, en el orden en que se pintan.
const PLATFORM_STYLES: Array[String] = ["dock", "dock", "dock", "ledge", "ledge", "walkway", "ledge", "walkway", "walkway", "ledge", "ledge", "ledge", "ledge", "walkway", "ledge", "walkway", "ledge"]
## Faroles del plano jugable: [x, volteado].
const LANTERNS: Array = [[176.0, false], [480.0, false], [800.0, true], [1100.0, false], [1480.0, true], [1750.0, false], [1996.0, true]]

var planes: Dictionary = {}
var sea_plane: Node2D
var ground_plane: Node2D
var front_plane: Node2D
var vignette: ColorRect
var gate: Sprite2D
var faders: Array[Sprite2D] = []
var platform_art: Array[Dictionary] = []
var lantern_points: Array[Vector2] = []

var _canvases: Array[CanvasLayer] = []
var _materials: Dictionary = {}
var _sky_materials: Array[ShaderMaterial] = []
var _sea_material: ShaderMaterial
var _fogs: Array[ColorRect] = []
var _glows: Array[Sprite2D] = []
var _optional: Array[CanvasItem] = []
var _point_lights: Array[PointLight2D] = []
var _glow_texture: GradientTexture2D
var _add_material: CanvasItemMaterial
var _weather: WeatherController
var _time: float = 0.0
var _arena_mix: float = 0.0
var _built: bool = false
var _light_budget: int = 0


func _ready() -> void:
	add_to_group("depth_stage")
	process_priority = 100
	_glow_texture = _make_glow()
	_add_material = CanvasItemMaterial.new()
	_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for pair: Array in [[sky_layer, SKY_FACTOR], [distant_layer, DISTANT_FACTOR], [mid_layer, MID_FACTOR], [foreground_layer, FRONT_FACTOR]]:
		var layer: Parallax2D = pair[0]
		layer.ignore_camera_scroll = true
		layer.repeat_size = Vector2.ZERO
		layer.repeat_times = 1
		layer.follow_viewport = false
		layer.scroll_scale = Vector2(pair[1], 1.0)
		planes[String(layer.name)] = {"node": layer, "factor": pair[1]}
	foreground_sprite.visible = false
	_layers = [sky_layer, distant_layer, mid_layer, foreground_layer]
	RenderingServer.frame_pre_draw.connect(sync_planes)
	EventBus.graphics_profile_changed.connect(_on_profile_changed)
	call_deferred("_install_draw_canvases")


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(sync_planes):
		RenderingServer.frame_pre_draw.disconnect(sync_planes)
	var view: Viewport = get_viewport()
	if view != null:
		view.snap_2d_transforms_to_pixel = ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel", false)
		view.snap_2d_vertices_to_pixel = ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", false)


func plane_offset(factor: float, center_x: float) -> float:
	return (center_x - ORIGIN.x) * (1.0 - factor)


## Coordenada local de un plano para que la pieza quede a `shift` px del centro
## cuando la cámara pasa por `anchor`.
func _at(factor: float, anchor: float, shift: float = 0.0) -> float:
	return ORIGIN.x + (anchor - ORIGIN.x) * factor + shift


func _install_draw_canvases() -> void:
	var world: Node = get_parent()
	if world == null or _built:
		return
	_built = true
	_weather = world.get_node_or_null("WeatherRig") as WeatherController
	var bg: CanvasLayer = _canvas(world, "BgCanvas", -4)
	var sea: CanvasLayer = _canvas(world, "SeaCanvas", -3)
	var ground: CanvasLayer = _canvas(world, "GroundCanvas", -2)
	var front: CanvasLayer = _canvas(world, "FgCanvas", -1)
	for layer: Parallax2D in [sky_layer, distant_layer, mid_layer]:
		layer.reparent(bg, false)
	sea_plane = get_node("SeaLayer") as Node2D
	sea_plane.reparent(sea, false)
	sea_plane.z_index = -20
	planes["SeaLayer"] = {"node": sea_plane, "factor": SEA_FACTOR}
	var props: Node = world.get_node_or_null("Props")
	if props != null:
		gate = props.get_node_or_null("FortressGate") as Sprite2D
		if gate != null:
			gate.reparent(sea, false)
			gate.z_as_relative = false
			gate.z_index = -21
	for node_name: String in ["FloorLayer", "PlatformLayer", "DecorLayer"]:
		var tiles: TileMapLayer = world.get_node_or_null(node_name) as TileMapLayer
		if tiles != null:
			tiles.reparent(ground, false)
			# Las celdas conservan su colisión; solo dejan de dibujarse.
			tiles.self_modulate.a = 0.0
	ground_plane = Node2D.new()
	ground_plane.name = "GroundArt"
	ground.add_child(ground_plane)
	foreground_plane.reparent(front, false)
	foreground_plane.z_as_relative = true
	foreground_plane.z_index = 0
	planes["ForegroundPlane"] = {"node": foreground_plane, "factor": 1.12}
	front_plane = Node2D.new()
	front_plane.name = "FrontSilhouettes"
	front_plane.z_as_relative = false
	front_plane.z_index = 11
	world.add_child(front_plane)
	planes["FrontSilhouettes"] = {"node": front_plane, "factor": FRONT_FACTOR}
	_build_near_particles(front)

	_build_sky()
	_build_distant()
	_build_mid()
	_build_sea()
	_build_ground(ground)
	_build_foreground()
	_build_vignette(world)
	_apply_profile()
	sync_planes()


func _canvas(world: Node, id: String, index: int) -> CanvasLayer:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = id
	canvas.layer = index
	# La transformación se copia de la vista real en cada cuadro.
	canvas.follow_viewport_enabled = false
	world.add_child(canvas)
	_canvases.append(canvas)
	return canvas


func sync_planes() -> void:
	if not _built or not is_inside_tree():
		return
	var view: Transform2D = get_viewport().get_canvas_transform()
	for canvas: CanvasLayer in _canvases:
		canvas.transform = view
	var center: Vector2 = view.affine_inverse() * (get_viewport_rect().size * 0.5)
	for key: String in planes:
		var node: Node2D = planes[key]["node"]
		var factor: float = float(planes[key]["factor"])
		if SettingsManager != null:
			factor = SettingsManager.parallax_factor(factor)
		node.position = Vector2(plane_offset(factor, center.x), 0.0)


func _process(delta: float) -> void:
	if not _built:
		return
	_time += delta
	sync_planes()
	_update_faders(delta)
	var flash: float = 0.0
	if _weather != null and SettingsManager.is_shaders_enabled():
		flash = float(_weather.get("_flash")) * SettingsManager.flash_scale()
	var cx: float = _view_x()
	_arena_mix = smoothstep(1350.0, 1700.0, cx)
	var near_host: Node2D = planes.get("NearParticles", {}).get("node") as Node2D
	if near_host != null and near_host.visible:
		for child: Node in near_host.get_children():
			var ember := child as Sprite2D
			if ember == null:
				continue
			var base_y: float = float(ember.get_meta("base_y", ember.position.y))
			ember.position.y = base_y + sin(_time * 1.7 + ember.position.x * 0.02) * 6.0
	_assign_lights(cx)
	var sky_tint: Vector3 = Vector3(0.8, 0.86, 0.98).lerp(Vector3(0.9, 0.66, 0.74), _arena_mix)
	for mat: ShaderMaterial in _sky_materials:
		mat.set_shader_parameter("flash", flash * 0.5)
		mat.set_shader_parameter("tint", sky_tint)
	if _sea_material != null:
		_sea_material.set_shader_parameter("flash", flash * 0.4)
	for key: String in _materials:
		(_materials[key] as ShaderMaterial).set_shader_parameter("flash", flash * 0.25)
	for i in _glows.size():
		var glow: Sprite2D = _glows[i]
		var base: float = glow.get_meta("alpha")
		glow.modulate.a = base * (0.9 + 0.1 * sin(_time * 7.0 + i * 1.7) * sin(_time * 2.3 + i))


# Construcción ---------------------------------------------------------

func _material(style: String, id: String) -> ShaderMaterial:
	var key: String = style + "/" + id
	if _materials.has(key):
		return _materials[key]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shader("coast_prop")
	var size: Vector2 = CoastAssetCatalog.atlas(str(CoastAssetCatalog.piece(id).get("atlas", ""))).get_size()
	var r: Rect2 = CoastAssetCatalog.region(id)
	mat.set_shader_parameter("region", Vector4(r.position.x / size.x, r.position.y / size.y, r.size.x / size.x, r.size.y / size.y))
	var params: Dictionary = _style(style)
	for p: String in params:
		mat.set_shader_parameter(p, params[p])
	mat.set_meta("lit", bool(params.get("light_gain", 0.0) > 0.0))
	_materials[key] = mat
	return mat


static var _shader_cache: Dictionary = {}


func _shader(id: String) -> Shader:
	if not _shader_cache.has(id):
		_shader_cache[id] = load(SHADERS + id + ".gdshader")
	return _shader_cache[id]


func _style(style: String) -> Dictionary:
	var cold: Vector3 = Vector3(0.27, 0.35, 0.47)
	match style:
		"far":
			return {"tint": Vector3(0.6, 0.7, 0.9), "haze_color": cold, "haze": 0.62, "saturation": 0.4, "contrast": 0.75, "base_fog": 0.35, "base_fade": 0.35, "sharpen": 0.0}
		"far_warm":
			return {"tint": Vector3(0.7, 0.6, 0.75), "haze_color": Vector3(0.3, 0.24, 0.34), "haze": 0.6, "saturation": 0.5, "contrast": 0.8, "base_fog": 0.35, "base_fade": 0.35, "sharpen": 0.0}
		"mid":
			return {"tint": Vector3(0.5, 0.57, 0.74), "haze_color": Vector3(0.13, 0.18, 0.27), "haze": 0.42, "saturation": 0.6, "contrast": 0.9, "base_fog": 0.3, "base_fade": 0.15, "rim": 0.14, "sharpen": 0.1}
		"mid_warm":
			return {"tint": Vector3(0.55, 0.45, 0.56), "haze_color": Vector3(0.15, 0.1, 0.16), "haze": 0.45, "saturation": 0.7, "contrast": 0.9, "base_fog": 0.3, "base_fade": 0.15, "rim": 0.14, "rim_color": Vector3(1.0, 0.55, 0.45), "sharpen": 0.1}
		"back":
			return {"tint": Vector3(0.52, 0.58, 0.74), "haze_color": Vector3(0.1, 0.14, 0.22), "haze": 0.3, "saturation": 0.7, "rim": 0.16, "light_gain": 0.6}
		"gate":
			return {"tint": Vector3(0.62, 0.5, 0.6), "haze_color": Vector3(0.14, 0.08, 0.13), "haze": 0.35, "saturation": 0.8, "rim": 0.2, "rim_color": Vector3(1.0, 0.55, 0.4), "light_gain": 0.6}
		"ground":
			return {"tint": Vector3(0.95, 1.0, 1.12), "contrast": 1.12, "rim": 0.35, "rim_color": Vector3(0.75, 0.86, 1.0), "light_gain": 0.9, "sharpen": 0.45, "depth_shade": 0.6}
		"ground_warm":
			return {"tint": Vector3(1.02, 0.88, 0.94), "contrast": 1.12, "rim": 0.35, "rim_color": Vector3(1.0, 0.72, 0.62), "light_gain": 0.9, "sharpen": 0.45, "depth_shade": 0.6}
		"ground_low":
			return {"tint": Vector3(0.95, 1.0, 1.12), "contrast": 1.12, "rim": 0.35, "rim_color": Vector3(0.75, 0.86, 1.0), "light_gain": 0.9, "sharpen": 0.45, "base_fade": 0.45}
		"prop":
			return {"tint": Vector3(0.72, 0.78, 0.92), "rim": 0.15, "light_gain": 0.35}
		"cloth":
			return {"tint": Vector3(0.7, 0.7, 0.85), "haze": 0.15, "haze_color": Vector3(0.12, 0.16, 0.24), "sway": 10.0, "light_gain": 0.6}
		"low":
			return {"tint": Vector3(0.3, 0.34, 0.46), "saturation": 0.6, "rim": 0.1, "light_gain": 0.3}
		"front":
			return {"tint": Vector3(0.16, 0.18, 0.27), "saturation": 0.5, "rim": 0.1, "rim_color": Vector3(0.5, 0.6, 0.9), "sharpen": 0.0}
		"front_cloth":
			return {"tint": Vector3(0.26, 0.22, 0.32), "saturation": 0.7, "rim": 0.08, "sway": 14.0, "sharpen": 0.0}
	return {}


## Coloca una pieza con su pivote en `at` y la altura indicada en píxeles de mundo.
func _prop(parent: Node, id: String, at: Vector2, height: float, style: String, flip: bool = false) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	_dress(sprite, id, at, height / CoastAssetCatalog.region(id).size.y, style, flip)
	parent.add_child(sprite)
	return sprite


func _dress(sprite: Sprite2D, id: String, at: Vector2, k: float, style: String, flip: bool) -> void:
	var size: Vector2 = CoastAssetCatalog.region(id).size
	var pivot: Vector2 = CoastAssetCatalog.local_point(id)
	if id != "banner" and not CoastAssetCatalog.piece(id).has("part") and not CoastAssetCatalog.piece(id).has("surface") and id != "lantern":
		pivot.x = size.x * 0.5
	sprite.texture = CoastAssetCatalog.texture(id)
	sprite.centered = false
	sprite.flip_h = flip
	sprite.offset = Vector2(-(size.x - pivot.x) if flip else -pivot.x, -pivot.y)
	sprite.scale = Vector2(k, k)
	sprite.position = at
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.material = _material(style, id)
	sprite.set_meta("piece", id)


func _point_of(sprite: Sprite2D, key: String) -> Vector2:
	var id: String = sprite.get_meta("piece")
	var p: Vector2 = CoastAssetCatalog.local_point(id, key)
	if sprite.flip_h:
		p.x = CoastAssetCatalog.region(id).size.x - p.x
	return sprite.position + (p + sprite.offset) * sprite.scale


func _glow(parent: Node, at: Vector2, radius: float, color: Color) -> Sprite2D:
	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _glow_texture
	glow.material = _add_material
	glow.position = at
	glow.scale = Vector2.ONE * radius / 64.0
	glow.modulate = color
	glow.set_meta("alpha", color.a)
	parent.add_child(glow)
	_glows.append(glow)
	return glow


func _make_glow() -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


func _rect(parent: Node, area: Rect2, mat: Material, color: Color = Color.WHITE) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.position = area.position
	rect.size = area.size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	rect.color = color
	parent.add_child(rect)
	return rect


func _fog(parent: Node, y: float, height: float, color: Color, speed: float, seed_value: float) -> void:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shader("coast_fog")
	mat.set_shader_parameter("fog_color", color)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("seed", seed_value)
	var fog: ColorRect = _rect(parent, Rect2(-200, y, 3000, height), mat)
	fog.name = "Fog%d" % _fogs.size()
	_fogs.append(fog)


func _sky_piece(id: String, crop: Rect2, at: Vector2, fade_l: float, fade_r: float, mirror: bool) -> Sprite2D:
	var tex: Texture2D = CoastAssetCatalog.panorama()
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = id
	sprite.texture = tex
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = crop
	sprite.position = at
	sprite.scale = Vector2.ONE * PANO_SCALE
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shader("coast_sky")
	var size: Vector2 = tex.get_size()
	mat.set_shader_parameter("crop", Vector4(crop.position.x / size.x, crop.position.y / size.y, crop.size.x / size.x, crop.size.y / size.y))
	mat.set_shader_parameter("fade_left", fade_l)
	mat.set_shader_parameter("fade_right", fade_r)
	mat.set_shader_parameter("mirror", 1.0 if mirror else 0.0)
	mat.set_shader_parameter("saturation", 0.85)
	mat.set_shader_parameter("lower_shade", 0.3)
	sprite.material = mat
	_sky_materials.append(mat)
	sky_layer.add_child(sprite)
	return sprite


## Extensión horizontal cubierta por la panorámica y sus tramos vecinos.
func sky_span() -> Vector2:
	var span: Vector2 = Vector2(INF, -INF)
	for child: Node in sky_layer.get_children():
		var s: Sprite2D = child as Sprite2D
		if s != null and s.region_enabled:
			span.x = minf(span.x, s.position.x)
			span.y = maxf(span.y, s.position.x + s.region_rect.size.x * s.scale.x)
	return span


func _build_sky() -> void:
	# La panorámica no es repetible. Dos tramos vecinos, tomados de sus bordes y
	# reflejados sobre la junta, prolongan el cielo sin costura.
	var west: float = 290.0
	_sky_piece("SkyWest", Rect2(0, 0, west, 1024), PANO_POS + Vector2(-west * PANO_SCALE + 0.5, 0), 0.0, 0.0, true)
	_sky_piece("SkyEast", Rect2(1136, 0, 400, 1024), PANO_POS + Vector2(1536 * PANO_SCALE - 0.5, 0), 0.0, 0.0, true)
	_sky_piece("Panorama", Rect2(0, 0, 1536, 1024), PANO_POS, 0.0, 0.0, false)


func _build_distant() -> void:
	var f: float = DISTANT_FACTOR
	var items: Array = [
		["tower", 320, -215, 318, 150, "far", true],
		["rocks", 320, -200, 322, 60, "far", false],
		["wreck", 560, -40, 322, 70, "far", true],
		["tower", 760, 120, 312, 120, "far", false],
		["arch", 980, 80, 314, 110, "far", false],
		["tower", 1180, 120, 312, 150, "far", true],
		["stained_wall", 1400, 100, 314, 140, "far", false],
		["tower", 1728, -250, 316, 200, "far_warm", false],
		["tower", 1728, 300, 316, 170, "far_warm", true],
	]
	for it: Array in items:
		_prop(distant_layer, it[0], Vector2(_at(f, it[1], it[2]), it[3]), it[4], it[5], it[6])
	_fog(distant_layer, 210, 130, Color(0.45, 0.55, 0.7, 0.45), 4.0, 3.0)


func _build_mid() -> void:
	var f: float = MID_FACTOR
	var items: Array = [
		["rocks", 320, -250, 338, 100, "mid", false],
		["wreck", 440, 170, 352, 170, "mid", false],
		["rocks", 640, 120, 338, 64, "mid", true],
		["arch", 900, 120, 338, 220, "mid", false],
		["tower", 1120, 150, 340, 250, "mid", false],
		["stained_wall", 1330, 90, 338, 230, "mid", false],
		["stairs", 1520, 120, 338, 120, "mid", true],
		["tower", 1728, -150, 340, 250, "mid_warm", true],
	]
	for it: Array in items:
		var s: Sprite2D = _prop(mid_layer, it[0], Vector2(_at(f, it[1], it[2]), it[3]), it[4], it[5], it[6])
		if it[0] == "stained_wall":
			_glow(mid_layer, _point_of(s, "light"), 60.0, Color(1.0, 0.6, 0.35, 0.3))
	_fog(mid_layer, 250, 100, Color(0.36, 0.45, 0.6, 0.4), 9.0, 11.0)
	_place_arena_panorama()


func _build_sea() -> void:
	_sea_material = ShaderMaterial.new()
	_sea_material.shader = _shader("coast_sea")
	var sea: ColorRect = _rect(sea_plane, Rect2(-200, 276, 3000, 110), _sea_material)
	sea.name = "Swell"
	if gate != null:
		_dress(gate, "arch", Vector2(1890, 330), 290.0 / CoastAssetCatalog.region("arch").size.y, "gate", false)
		var halo: Sprite2D = _glow(gate.get_parent(), Vector2(1890, 190), 130.0, Color(1.0, 0.35, 0.25, 0.28))
		halo.z_as_relative = false
		halo.z_index = -22


func _surface(parent: Node, id: String, left: float, top: float, width: float, style: String, flip: bool = false) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	var k: float = width / CoastAssetCatalog.surface_width(id)
	_dress(sprite, id, Vector2(left, top), k, style, false)
	sprite.flip_h = flip
	parent.add_child(sprite)
	return sprite


func _build_ground(ground: CanvasLayer) -> void:
	var back: Node2D = Node2D.new()
	back.name = "BackProps"
	ground_plane.add_child(back)
	var props: Node = get_parent().get_node_or_null("Props")
	# Los nodos Props se conservan; su dibujo pasa detrás del suelo con el arte nuevo.
	var dressing: Dictionary = {
		"ShipwreckA": ["wreck", Vector2(30, 330), 140.0, false],
		"ShipwreckB": ["rocks", Vector2(640, 328), 44.0, true],
		"ColumnA": ["pillar", Vector2(400, 326), 150.0, false],
		"ColumnB": ["pillar", Vector2(1040, 326), 180.0, true],
		"ColumnC": ["pillar", Vector2(1700, 326), 190.0, false],
		"VegetationA": ["rocks", Vector2(270, 328), 36.0, false],
		"VegetationB": ["rocks", Vector2(1200, 328), 42.0, true],
	}
	if props != null:
		for id: String in dressing:
			var holder: Sprite2D = props.get_node_or_null(id) as Sprite2D
			var d: Array = dressing[id]
			var art: Sprite2D = _prop(back, d[0], d[1], d[2], "back", d[3])
			art.name = id + "Art"
			if holder != null:
				holder.texture = art.texture
				holder.self_modulate.a = 0.0
				holder.position = d[1]
	_prop(back, "stairs", Vector2(1600, 326), 90.0, "back", false)
	_prop(back, "pillar", Vector2(2030, 330), 260.0, "back", true)
	_prop(back, "banner", Vector2(1052, 180), 70.0, "cloth", false)
	_prop(back, "banner", Vector2(1688, 186), 64.0, "cloth", true)
	_optional.append(_prop(back, "rocks", Vector2(900, 328), 34.0, "back", false))
	_optional.append(_prop(back, "rocks", Vector2(1330, 328), 38.0, "back", true))

	for l: Array in LANTERNS:
		var lamp: Sprite2D = _prop(back, "lantern", Vector2(l[0], 323), 84.0, "prop", l[1])
		var p: Vector2 = _point_of(lamp, "light")
		lantern_points.append(p)
		_glow(back, p, 56.0, Color(1.0, 0.55, 0.22, 0.45))
		_glow(back, p, 12.0, Color(1.0, 0.75, 0.45, 0.6))
		var light: PointLight2D = PointLight2D.new()
		light.texture = _glow_texture
		light.texture_scale = 2.2
		light.color = Color(1.0, 0.66, 0.36)
		light.energy = 0.9
		light.position = p
		extra_lights.add_child(light)
		_point_lights.append(light)

	var floor_art: Node2D = Node2D.new()
	floor_art.name = "FloorArt"
	ground_plane.add_child(floor_art)
	for run: Array in GROUND_RUNS:
		_ground_run(floor_art, run[0], run[1], run[2])
	# Rocas que tapan las juntas entre tramos y rompen la repetición.
	for i in [400.0, 700.0, 1040.0, 1380.0, 1720.0].size():
		var jx: float = [400.0, 700.0, 1040.0, 1380.0, 1720.0][i]
		_prop(floor_art, "rocks", Vector2(jx, 372), 50.0, "low", i % 2 == 1)

	var plats: Node2D = Node2D.new()
	plats.name = "PlatformArt"
	ground_plane.add_child(plats)
	var layer: TileMapLayer = ground.get_node_or_null("PlatformLayer") as TileMapLayer
	if layer != null:
		var spans: Array[Rect2] = tile_spans(layer)
		for i in spans.size():
			var r: Rect2 = spans[i]
			var id: String = PLATFORM_STYLES[i % PLATFORM_STYLES.size()]
			var style: String = "ground_warm" if r.position.x > 1700.0 else "ground"
			if r.position.y >= 256.0:
				# Las plataformas bajas se desvanecen por debajo para no fundirse con el suelo.
				id = "ledge" if id == "walkway" else id
				style = "ground_low"
			var art: Sprite2D = _surface(plats, id, r.position.x, r.position.y, r.size.x, style, i % 2 == 1)
			platform_art.append({"collision": r, "sprite": art, "piece": id})
	var decor: TileMapLayer = ground.get_node_or_null("DecorLayer") as TileMapLayer
	if decor != null:
		for r: Rect2 in tile_spans(decor):
			var block: Sprite2D = Sprite2D.new()
			_dress(block, "block", r.position, 1.0, "ground_warm" if r.position.x > 1700.0 else "ground", false)
			block.scale = r.size / CoastAssetCatalog.region("block").size
			plats.add_child(block)
			platform_art.append({"collision": r, "sprite": block, "piece": "block"})


func _ground_run(parent: Node, from: float, to: float, style: String) -> void:
	var look: String = "ground_warm" if style == "arena" else "ground"
	var fill: ColorRect = _rect(parent, Rect2(from, FLOOR_Y + (22.0 if style == "dock" else 8.0), to - from, 70), null, Color(0.05, 0.06, 0.1))
	fill.z_index = -1
	var pieces: Array[String] = ["walk_bay", "walk_bay_b", "walkway"]
	var k: float = 0.3
	if style == "dock":
		pieces = ["dock"]
		k = 0.27
	elif style == "ruin":
		pieces = ["walkway", "walk_bay_b", "walk_bay"]
	elif style == "arena":
		pieces = ["walk_bay_b", "walk_bay"]
		k = 0.34
	var total: float = 0.0
	var run: Array[String] = []
	while total < to - from - 30.0:
		var id: String = pieces[run.size() % pieces.size()]
		run.append(id)
		total += CoastAssetCatalog.surface_width(id) * k
	var fit: float = (to - from) / total
	var x: float = from
	for i in run.size():
		var w: float = CoastAssetCatalog.surface_width(run[i]) * k * fit
		_surface(parent, run[i], x, FLOOR_Y, w + 0.5, look, style != "stone" and i % 2 == 1)
		x += w


## Agrupa celdas contiguas de una fila en rectángulos de mundo.
static func tile_spans(layer: TileMapLayer) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var cells: Array[Vector2i] = layer.get_used_cells()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	for c: Vector2i in cells:
		var r: Rect2 = Rect2(Vector2(c) * 16.0, Vector2(16, 16))
		if not out.is_empty() and out[-1].position.y == r.position.y and is_equal_approx(out[-1].end.x, r.position.x):
			out[-1] = out[-1].merge(r)
		else:
			out.append(r)
	return out


## Ilustración compuesta de la arena. Una sola copia, sin recorte en planos falsos y sin colisión.
func _place_arena_panorama() -> void:
	var path: String = "res://assets/herald_arena_v0161/backgrounds/herald_arena_panorama.png"
	if distant_layer == null or not ResourceLoader.exists(path):
		return
	var sprite := Sprite2D.new()
	sprite.name = "HeraldArenaPanorama"
	sprite.texture = load(path) as Texture2D
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var height: float = 196.0
	var scale_k: float = height / maxf(float(sprite.texture.get_height()), 1.0)
	sprite.scale = Vector2(scale_k, scale_k)
	var width: float = float(sprite.texture.get_width()) * scale_k
	sprite.position = Vector2(_at(DISTANT_FACTOR, 1888.0, -width * 0.5), 118.0)
	sprite.z_index = -2
	sprite.modulate = Color(0.82, 0.78, 0.86, 0.92)
	distant_layer.add_child(sprite)


## Partículas cercanas propias, factor hasta 1.50. No son un plano pintado nuevo.
func _build_near_particles(front: CanvasLayer) -> void:
	var host := Node2D.new()
	host.name = "NearParticles"
	host.z_as_relative = false
	host.z_index = 12
	front.add_child(host)
	planes["NearParticles"] = {"node": host, "factor": 1.5}
	var spots: Array[float] = [240.0, 520.0, 860.0, 1180.0, 1510.0, 1760.0, 1920.0]
	for i in spots.size():
		var ember := Sprite2D.new()
		ember.texture = _glow_texture
		ember.material = _add_material
		ember.centered = true
		ember.scale = Vector2.ONE * 0.08
		ember.modulate = Color(1.0, 0.55, 0.28, 0.55)
		ember.position = Vector2(_at(1.5, spots[i], 0.0), 250.0 + float(i % 3) * 12.0)
		ember.set_meta("base_y", ember.position.y)
		host.add_child(ember)


func _build_foreground() -> void:
	var spots: Array = [[320, -200], [520, 80], [760, -40], [980, 120], [1200, 0], [1420, 100], [1640, -60], [1728, 230]]
	for i in spots.size():
		var s: Array = spots[i]
		_prop(foreground_plane, "rocks", Vector2(_at(1.12, s[0], s[1]), 396), 64.0 + (i % 3) * 6.0, "low", i % 2 == 1)
	var f: float = FRONT_FACTOR
	var hanging: Array = [[420, 220, false], [820, 200, true], [1180, 230, false], [1500, 210, true]]
	for h: Array in hanging:
		faders.append(_prop(front_plane, "banner", Vector2(_at(f, h[0], h[1]), -14), 100.0, "front_cloth", h[2]))
	for c: Array in [[640, 260], [660, 280], [1000, 240], [1340, 250], [1360, 272]]:
		faders.append(_prop(front_plane, "chain", Vector2(_at(f, c[0], c[1]), -20), 90.0 + float(int(c[0]) % 40), "front"))
	for p: Array in [[320, -290, false], [700, 300, true], [1100, 300, false], [1450, 300, true]]:
		faders.append(_prop(front_plane, "rocks", Vector2(_at(f, p[0], p[1]), 410), 110.0, "front", p[2]))


func _build_vignette(world: Node) -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "GradeCanvas"
	canvas.layer = 0
	world.add_child(canvas)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _shader("coast_vignette")
	vignette = _rect(canvas, Rect2(0, 0, 640, 360), mat)
	vignette.name = "Vignette"


# Primer plano ---------------------------------------------------------

func world_rect(sprite: Sprite2D) -> Rect2:
	var r: Rect2 = sprite.get_rect()
	return Rect2(sprite.global_position + r.position * sprite.scale, r.size * sprite.scale)


func _threat_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var alia: Node2D = get_tree().get_first_node_in_group("alia_marker") as Node2D
	if alia != null:
		out.append(Rect2(alia.global_position + Vector2(-36, -84), Vector2(72, 84)))
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var e: EnemyBase = node as EnemyBase
		if e != null and not e.is_dead():
			var boss: bool = e.spawn_key == HeraldArena.SPAWN_KEY
			out.append(Rect2(e.global_position + (Vector2(-130, -200) if boss else Vector2(-44, -80)), Vector2(260, 200) if boss else Vector2(88, 80)))
	for node: Node in get_tree().get_nodes_in_group("boss_hazards"):
		if node is Node2D:
			out.append(Rect2((node as Node2D).global_position - Vector2(60, 120), Vector2(120, 140)))
	return out


func _update_faders(delta: float) -> void:
	if front_plane == null or not front_plane.visible:
		return
	var threats: Array[Rect2] = _threat_rects()
	for sprite: Sprite2D in faders:
		var area: Rect2 = world_rect(sprite)
		var goal: float = 1.0
		for t: Rect2 in threats:
			if area.intersects(t):
				goal = FADED_ALPHA
				break
		sprite.modulate.a = move_toward(sprite.modulate.a, goal, delta * 4.0)


# Perfiles -------------------------------------------------------------

func _apply_profile() -> void:
	if not _built:
		return
	var profile: GraphicsProfile = SettingsManager.current_profile
	var level: int = profile.ambient_complexity if profile != null else 1
	var shaders_on: bool = SettingsManager.is_shaders_enabled()
	# En alta resolución, ajustar a la rejilla lógica de 640x360 hace vibrar el parallax.
	var snap: bool = not SettingsManager.is_high_res_render()
	get_viewport().snap_2d_transforms_to_pixel = snap
	get_viewport().snap_2d_vertices_to_pixel = snap
	var fog_on: bool = SettingsManager.is_fog_enabled() and shaders_on
	for i in _fogs.size():
		_fogs[i].visible = fog_on
	for item: CanvasItem in _optional:
		item.visible = level >= 1
	front_plane.visible = level >= 1
	var near: Node2D = planes.get("NearParticles", {}).get("node") as Node2D
	if near != null:
		near.visible = SettingsManager.is_particles_enabled() and level >= 1
	vignette.visible = SettingsManager.is_postprocess_enabled()
	for mat: ShaderMaterial in _sky_materials:
		mat.set_shader_parameter("waves", 1.0 if shaders_on else 0.0)
	var count: int = mini(lantern_points.size(), MAX_LIGHTS) if shaders_on else 0
	var packed: PackedVector4Array = PackedVector4Array()
	for i in MAX_LIGHTS:
		var p: Vector2 = lantern_points[i] if i < lantern_points.size() else Vector2.ZERO
		packed.append(Vector4(p.x, p.y, 120.0, 0.9))
	for key: String in _materials:
		var mat: ShaderMaterial = _materials[key]
		mat.set_shader_parameter("light_count", count if mat.get_meta("lit") else 0)
		mat.set_shader_parameter("lights", packed)
		if not shaders_on:
			mat.set_shader_parameter("sway", 0.0)
		else:
			mat.set_shader_parameter("sway", _style(key.get_slice("/", 0)).get("sway", 0.0))
	_light_budget = profile.max_point_lights if profile != null and level >= 1 and SettingsManager.is_lights_enabled() else 0
	_assign_lights(_view_x())
	for glow: Sprite2D in _glows:
		glow.visible = level >= 1 or float(glow.scale.x) < 0.5


func _view_x() -> float:
	var cam: Camera2D = get_viewport().get_camera_2d()
	return cam.get_screen_center_position().x if cam != null else ORIGIN.x


## Reparte el presupuesto de luces entre los faroles más cercanos a la vista.
func _assign_lights(cx: float) -> void:
	for light: PointLight2D in _point_lights:
		var d: float = absf(light.position.x - cx)
		var rank: int = 0
		for other: PointLight2D in _point_lights:
			if absf(other.position.x - cx) < d:
				rank += 1
		light.enabled = rank < _light_budget and d < 480.0


func active_light_count() -> int:
	var n: int = 0
	for light: PointLight2D in _point_lights:
		n += 1 if light.enabled else 0
	return n
