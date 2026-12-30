class_name DepthStage
extends Node2D

## Motor de profundidad 2.5D con cinco planos. Independiente de la lógica de sala.

@export var playable_width: float = 2048.0

@onready var sky_layer: Parallax2D = $SkyHorizon
@onready var distant_layer: Parallax2D = $DistantArchitecture
@onready var mid_layer: Parallax2D = $MidArchitecture
@onready var sea_sprite: Sprite2D = $SeaLayer/SeaSprite
@onready var foreground_layer: Parallax2D = $Foreground
@onready var extra_lights: Node2D = $AccentLights

var _layers: Array[Parallax2D] = []


func _ready() -> void:
	add_to_group("depth_stage")
	_layers = [sky_layer, distant_layer, mid_layer, foreground_layer]
	for layer in _layers:
		if layer != null:
			layer.repeat_size.x = maxf(layer.repeat_size.x, playable_width)
	_repeat_sea()
	_apply_profile()
	EventBus.graphics_profile_changed.connect(_on_profile_changed)


func plane_count() -> int:
	var count := 0
	for child in get_children():
		if child is Parallax2D:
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
		# El Parallax2D de primer plano se dibuja delante de ALIA aunque su z sea negativo.
		# En el punto de aparición tapa las piernas con un rectángulo oscuro. Queda fuera del gameplay.
		foreground_layer.visible = false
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
