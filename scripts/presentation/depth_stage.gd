class_name DepthStage
extends Node2D

## Motor de profundidad 2.5D con cinco planos. Independiente de la lógica de sala.

@export var playable_width: float = 2048.0

@onready var sky_layer: Parallax2D = $SkyHorizon
@onready var distant_layer: Parallax2D = $DistantArchitecture
@onready var mid_layer: Parallax2D = $MidArchitecture
@onready var sea_sprite: Sprite2D = $SeaLayer/SeaSprite
@onready var foreground_layer: Parallax2D = $Foreground
@onready var foreground_sprite: Sprite2D = $Foreground/ForegroundSprite
@onready var foreground_plane: Node2D = $ForegroundPlane
@onready var extra_lights: Node2D = $AccentLights

var _layers: Array[Parallax2D] = []
var _foreground_copies: Array[Sprite2D] = []


func _ready() -> void:
	add_to_group("depth_stage")
	# La cámara mueve el encuadre en física. Sincronizar al final del idle deja el plano alineado.
	process_priority = 100
	if not RenderingServer.frame_pre_draw.is_connected(_sync_foreground_plane):
		RenderingServer.frame_pre_draw.connect(_sync_foreground_plane)
	_layers = [sky_layer, distant_layer, mid_layer, foreground_layer]
	for layer in _layers:
		if layer == null or layer == foreground_layer:
			continue
		layer.repeat_size.x = maxf(layer.repeat_size.x, playable_width)
	# El primer plano mide 1280 px. Estirar su repetición al ancho de la sala deja huecos.
	_repeat_sea()
	_build_foreground_plane()
	_apply_profile()
	EventBus.graphics_profile_changed.connect(_on_profile_changed)
	# Diferido: el laboratorio pinta el suelo en su _ready y todavía busca World/FloorLayer.
	call_deferred("_install_draw_canvases")


func _process(_delta: float) -> void:
	_sync_foreground_plane()


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_sync_foreground_plane):
		RenderingServer.frame_pre_draw.disconnect(_sync_foreground_plane)


func plane_count() -> int:
	var count := 0
	var scope: Node = get_parent() if get_parent() != null else self
	for node in scope.find_children("*", "Parallax2D", true, false):
		count += 1
	if get_node_or_null("PlayablePlane") != null:
		count += 1
	return count


func _apply_profile() -> void:
	var shaders_on := SettingsManager.is_shaders_enabled()
	var complexity := 1
	if SettingsManager.current_profile != null:
		complexity = SettingsManager.current_profile.ambient_complexity
	if distant_layer != null:
		distant_layer.visible = complexity >= 0
	if mid_layer != null:
		mid_layer.visible = complexity >= 1
	if foreground_layer != null:
		# El Parallax2D sigue el desplazamiento, pero su sprite no se dibuja:
		# en Godot 4.8 esa repetición queda delante de los actores aunque el z sea negativo.
		foreground_layer.visible = complexity >= 0
	if foreground_sprite != null:
		foreground_sprite.visible = false
	if foreground_plane != null:
		foreground_plane.visible = complexity >= 0
		foreground_plane.z_as_relative = true
		foreground_plane.z_index = 0
	if extra_lights != null:
		extra_lights.visible = SettingsManager.is_lights_enabled() and complexity >= 1
		var max_lights := 1
		if SettingsManager.current_profile != null:
			max_lights = SettingsManager.current_profile.max_point_lights
		var i := 0
		for child in extra_lights.get_children():
			if child is PointLight2D:
				(child as PointLight2D).enabled = i < max_lights and SettingsManager.is_lights_enabled()
				if SettingsManager.is_shadows_enabled():
					(child as PointLight2D).shadow_enabled = SettingsManager.current_profile.shadow_scale > 0.2
				else:
					(child as PointLight2D).shadow_enabled = false
				i += 1
	if sea_sprite != null:
		sea_sprite.visible = true
		if shaders_on:
			if sea_sprite.material == null:
				sea_sprite.material = _make_sea_material()
		else:
			sea_sprite.material = null
	_set_layer_haze(sky_layer, shaders_on)
	_set_layer_haze(distant_layer, shaders_on)
	_set_layer_haze(mid_layer, shaders_on and complexity >= 1)


func _set_layer_haze(layer: Parallax2D, enabled: bool) -> void:
	if layer == null:
		return
	for child in layer.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			if enabled:
				if item.material == null:
					item.material = _make_haze_material()
			else:
				item.material = null


func _make_sea_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/provisional/v011/shaders/sea_wave_provisional.gdshader")
	return mat


func _make_haze_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/provisional/v011/shaders/haze_depth_provisional.gdshader")
	return mat


func _on_profile_changed(_id: String) -> void:
	_apply_profile()


func _build_foreground_plane() -> void:
	if foreground_plane == null or foreground_sprite == null or foreground_sprite.texture == null:
		return
	foreground_plane.z_as_relative = true
	foreground_plane.z_index = 0
	for child in foreground_plane.get_children():
		child.queue_free()
	_foreground_copies.clear()
	# La textura provisional trae dos masas negras opacas por encima de las rocas
	# (x 0..89 e y 1180..1269, desde y≈270). En el punto de aparición esa masa
	# cae sobre las piernas de ALIA. Las rocas empiezan en y=327: se deja solo esa franja.
	var draw_texture := _foreground_texture_without_cover()
	for _i in 4:
		var copy := foreground_sprite.duplicate() as Sprite2D
		copy.visible = true
		copy.z_as_relative = true
		copy.z_index = 0
		if draw_texture != null:
			copy.texture = draw_texture
		foreground_plane.add_child(copy)
		_foreground_copies.append(copy)
	_sync_foreground_plane()


func _foreground_texture_without_cover() -> Texture2D:
	var source := foreground_sprite.texture
	if source == null:
		return null
	var image := source.get_image()
	if image == null:
		return source
	if image.is_compressed():
		image.decompress()
	# y=327 es el techo más alto de las rocas fuera de las masas negras.
	var rock_top := 327
	for y in range(mini(rock_top, image.get_height())):
		for x in range(image.get_width()):
			var pixel := image.get_pixel(x, y)
			if pixel.a <= 0.0:
				continue
			pixel.a = 0.0
			image.set_pixel(x, y, pixel)
	return ImageTexture.create_from_image(image)


func _sync_foreground_plane() -> void:
	if foreground_plane == null or foreground_sprite == null or foreground_layer == null:
		return
	if _foreground_copies.is_empty() or not foreground_plane.visible:
		return
	var step := float(foreground_sprite.texture.get_width()) * absf(foreground_sprite.scale.x)
	step = maxf(step, 1.0)
	var base := foreground_sprite.global_position
	var focus_x := base.x
	var camera := get_viewport().get_camera_2d()
	if camera != null:
		focus_x = camera.get_screen_center_position().x
	var first_x := base.x
	while first_x > focus_x - step:
		first_x -= step
	while first_x + foreground_sprite.texture.get_width() < focus_x - 360.0:
		first_x += step
	for i in _foreground_copies.size():
		var copy := _foreground_copies[i]
		_place_foreground_copy(copy, Vector2(first_x + step * float(i), base.y))
		copy.visible = true


func _place_foreground_copy(copy: Sprite2D, world_pos: Vector2) -> void:
	# FgCanvas no sigue el viewport: sus hijos viven en píxeles de pantalla
	# y hay que proyectar la posición de mundo.
	var canvas := foreground_plane.get_parent() as CanvasLayer
	var camera := get_viewport().get_camera_2d()
	if canvas != null and not canvas.follow_viewport_enabled and camera != null:
		var view := get_viewport().get_visible_rect().size
		var zoom := camera.zoom
		var half := Vector2(view.x * 0.5 / maxf(zoom.x, 0.001), view.y * 0.5 / maxf(zoom.y, 0.001))
		var top_left := camera.get_screen_center_position() - half
		copy.position = (world_pos - top_left) * zoom
		copy.scale = foreground_sprite.scale * zoom
		return
	copy.scale = foreground_sprite.scale
	copy.global_position = world_pos


func _install_draw_canvases() -> void:
	# En Godot 4.8 el z negativo no deja el primer plano detrás de los actores:
	# el Parallax2D y el mismo sprite en el canvas principal se dibujan encima.
	# Capas propias, de atrás hacia delante: fondos, mar, suelo, primer plano, actores.
	# FgCanvas no sigue el viewport; la posición de sus copias se proyecta a pantalla.
	var world := get_parent()
	if world == null or world.get_node_or_null("FgCanvas") != null:
		return
	var bg := _make_follow_canvas(world, "BgCanvas", -4)
	var sea := _make_follow_canvas(world, "SeaCanvas", -3)
	var ground := _make_follow_canvas(world, "GroundCanvas", -2)
	var front := _make_follow_canvas(world, "FgCanvas", -1)
	front.follow_viewport_enabled = false
	_reparent_keep(sky_layer, bg)
	_reparent_keep(distant_layer, bg)
	_reparent_keep(mid_layer, bg)
	_reparent_keep(get_node_or_null("SeaLayer"), sea)
	var props := world.get_node_or_null("Props")
	if props != null:
		var gate := props.get_node_or_null("FortressGate") as Sprite2D
		_reparent_keep(gate, sea)
		_clear_fortress_opening(gate)
	for node_name in ["FloorLayer", "PlatformLayer", "DecorLayer"]:
		var ground_item := world.get_node_or_null(node_name) as CanvasItem
		if ground_item == null:
			continue
		ground_item.reparent(ground)
		ground_item.z_as_relative = true
		ground_item.z_index = 0
	if foreground_plane != null:
		foreground_plane.reparent(front)
		foreground_plane.z_as_relative = true
		foreground_plane.z_index = 0
		for copy in _foreground_copies:
			copy.z_as_relative = true
			copy.z_index = 0


func _clear_fortress_opening(gate: Sprite2D) -> void:
	# La masa opaca de fortress_gate_provisional.png se ve como un rectángulo negro
	# junto al alma de la Costa. Se deja solo el contorno y el dintel, sin el bloque sólido.
	if gate == null or gate.texture == null:
		return
	var image := gate.texture.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	var width := image.get_width()
	var height := image.get_height()
	var source := Image.create(width, height, false, image.get_format())
	source.copy_from(image)
	for y in height:
		for x in width:
			var pixel := source.get_pixel(x, y)
			if pixel.a <= 0.0:
				continue
			var trim := pixel.r > 0.25 and pixel.g > 0.12 and pixel.b < 0.2
			if trim or _fortress_edge(source, x, y):
				continue
			pixel.a = 0.0
			image.set_pixel(x, y, pixel)
	gate.texture = ImageTexture.create_from_image(image)


func _fortress_edge(image: Image, x: int, y: int) -> bool:
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			if ox == 0 and oy == 0:
				continue
			var nx := x + ox
			var ny := y + oy
			if nx < 0 or ny < 0 or nx >= image.get_width() or ny >= image.get_height():
				return true
			if image.get_pixel(nx, ny).a <= 0.0:
				return true
	return false


func _make_follow_canvas(world: Node, node_name: String, layer: int) -> CanvasLayer:
	var canvas := CanvasLayer.new()
	canvas.name = node_name
	canvas.layer = layer
	canvas.follow_viewport_enabled = true
	world.add_child(canvas)
	return canvas


func _reparent_keep(node: Node, canvas: CanvasLayer) -> void:
	if node == null or canvas == null:
		return
	node.reparent(canvas)


func _repeat_sea() -> void:
	if sea_sprite == null or sea_sprite.texture == null:
		return
	var parent := sea_sprite.get_parent()
	if parent == null:
		return
	var step := float(sea_sprite.texture.get_width()) * sea_sprite.scale.x
	var copies := int(ceil(playable_width / maxf(step, 1.0))) + 1
	for i in range(1, copies):
		var extra := sea_sprite.duplicate() as Sprite2D
		extra.position.x = sea_sprite.position.x + step * float(i)
		parent.add_child(extra)
