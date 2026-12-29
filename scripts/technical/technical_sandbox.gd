class_name TechnicalSandbox
extends Node2D

## Escena de validación técnica heredada de V0.0.1 (regresión QA).
## Pinta el TileMapLayer si hace falta y aplica el perfil gráfico de runtime.

const TILE_SOURCE_ID: int = 0
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const PLATFORM_ATLAS: Vector2i = Vector2i(1, 0)
const WORLD_WIDTH_TILES: int = 80
const FLOOR_ROW: int = 20

@onready var floor_layer: TileMapLayer = $World/FloorLayer
@onready var platform_layer: TileMapLayer = $World/PlatformLayer
@onready var canvas_modulate: CanvasModulate = $World/CanvasModulate
@onready var key_light: PointLight2D = $World/KeyLight
@onready var fill_light: DirectionalLight2D = $World/FillLight
@onready var ash: GPUParticles2D = $World/AshParticles
@onready var haze_layers: Array[Parallax2D] = []
@onready var title_label: Label = $UI/TitleLabel
@onready var hint_label: Label = $UI/HintLabel


func _ready() -> void:
	_collect_parallax()
	_ensure_tileset()
	_paint_level_if_needed()
	_apply_graphics_profile()
	_localize_ui()
	EventBus.graphics_profile_changed.connect(_on_graphics_profile_changed)


func _collect_parallax() -> void:
	haze_layers.clear()
	for child in $World/Backgrounds.get_children():
		if child is Parallax2D:
			haze_layers.append(child)


func _ensure_tileset() -> void:
	if floor_layer.tile_set == null:
		floor_layer.tile_set = load("res://assets/provisional/tiles/costa_tileset_provisional.tres")
	if platform_layer.tile_set == null:
		platform_layer.tile_set = floor_layer.tile_set


func _paint_level_if_needed() -> void:
	if floor_layer.get_used_cells().is_empty():
		for x in range(WORLD_WIDTH_TILES):
			floor_layer.set_cell(Vector2i(x, FLOOR_ROW), TILE_SOURCE_ID, FLOOR_ATLAS)
			floor_layer.set_cell(Vector2i(x, FLOOR_ROW + 1), TILE_SOURCE_ID, FLOOR_ATLAS)
	if platform_layer.get_used_cells().is_empty():
		_paint_platform(10, 16, 8)
		_paint_platform(24, 13, 7)
		_paint_platform(38, 16, 6)
		_paint_platform(50, 12, 8)
		_paint_platform(64, 15, 7)


func _paint_platform(start_x: int, row: int, width: int) -> void:
	for x in range(start_x, start_x + width):
		platform_layer.set_cell(Vector2i(x, row), TILE_SOURCE_ID, PLATFORM_ATLAS)


func _apply_graphics_profile() -> void:
	var lights_on: bool = SettingsManager.is_lights_enabled()
	if canvas_modulate != null:
		canvas_modulate.color = Color(0.72, 0.66, 0.74, 1.0) if lights_on else Color(1, 1, 1, 1)
	if key_light != null:
		key_light.enabled = lights_on
		if SettingsManager.current_profile != null:
			key_light.energy = 1.35 * SettingsManager.current_profile.light_energy_scale
		var alia := get_node_or_null("World/AliaMarker") as Node2D
		if alia != null:
			key_light.global_position = alia.global_position + Vector2(0, -20)
	if fill_light != null:
		fill_light.enabled = lights_on
	if ash != null:
		ash.emitting = SettingsManager.is_particles_enabled()
		if SettingsManager.current_profile != null:
			ash.amount = max(1, int(24.0 * SettingsManager.current_profile.particle_amount_scale))
	var shaders_on: bool = SettingsManager.is_shaders_enabled()
	for layer in haze_layers:
		_set_layer_shader(layer, shaders_on)


func _set_layer_shader(layer: Parallax2D, enabled: bool) -> void:
	for child in layer.get_children():
		if child is CanvasItem:
			var item := child as CanvasItem
			if enabled:
				if item.material == null:
					item.material = load("res://assets/provisional/shaders/haze_material_provisional.tres")
			else:
				item.material = null


func _localize_ui() -> void:
	if title_label != null:
		title_label.text = LocalizationService.t("sandbox.title")
	if hint_label != null:
		hint_label.text = LocalizationService.t("sandbox.hint")


func _process(_delta: float) -> void:
	if key_light == null or not key_light.enabled:
		return
	var alia := get_node_or_null("World/AliaMarker") as Node2D
	if alia != null:
		key_light.global_position = alia.global_position + Vector2(0, -20)


func _on_graphics_profile_changed(_profile_id: String) -> void:
	_apply_graphics_profile()
