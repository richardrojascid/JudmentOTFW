class_name CostaApocalipsisSala01
extends Node2D

## Primera sala jugable provisional de Costa del Apocalipsis (V0.0.2).

const TILE_SOURCE_ID: int = 0
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const PLATFORM_ATLAS: Vector2i = Vector2i(1, 0)
const ACCENT_ATLAS: Vector2i = Vector2i(2, 0)
const ROOM_WIDTH_TILES: int = 48
const FLOOR_ROW: int = 20
const SCENE_PATH: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"

@onready var floor_layer: TileMapLayer = $World/FloorLayer
@onready var platform_layer: TileMapLayer = $World/PlatformLayer
@onready var decor_layer: TileMapLayer = $World/DecorLayer
@onready var canvas_modulate: CanvasModulate = $World/CanvasModulate
@onready var key_light: PointLight2D = $World/KeyLight
@onready var fill_light: DirectionalLight2D = $World/FillLight
@onready var ash: GPUParticles2D = $World/AshParticles
@onready var title_label: Label = $UI/TitleLabel
@onready var hint_label: Label = $UI/HintLabel
@onready var relic_status_label: Label = $UI/RelicStatusLabel

var _haze_layers: Array[Parallax2D] = []


func _ready() -> void:
	_collect_parallax()
	_ensure_tileset()
	_paint_room_if_needed()
	_apply_graphics_profile()
	_localize_ui()
	EventBus.graphics_profile_changed.connect(_on_graphics_profile_changed)
	EventBus.relic_collected.connect(_on_relic_collected)
	_update_relic_status()


func _collect_parallax() -> void:
	_haze_layers.clear()
	for child in $World/Backgrounds.get_children():
		if child is Parallax2D:
			_haze_layers.append(child)


func _ensure_tileset() -> void:
	var tileset := load("res://assets/provisional/tiles/costa_tileset_provisional.tres") as TileSet
	for layer in [floor_layer, platform_layer, decor_layer]:
		if layer != null and layer.tile_set == null:
			layer.tile_set = tileset


func _paint_room_if_needed() -> void:
	if floor_layer.get_used_cells().is_empty():
		for x in range(ROOM_WIDTH_TILES):
			floor_layer.set_cell(Vector2i(x, FLOOR_ROW), TILE_SOURCE_ID, FLOOR_ATLAS)
			floor_layer.set_cell(Vector2i(x, FLOOR_ROW + 1), TILE_SOURCE_ID, FLOOR_ATLAS)
	if platform_layer.get_used_cells().is_empty():
		_paint_platform(6, 17, 5)
		_paint_platform(14, 14, 4)
		_paint_platform(22, 16, 6)
		_paint_platform(32, 13, 5)
		_paint_platform(40, 15, 4)
	if decor_layer.get_used_cells().is_empty():
		for x in [0, 1, ROOM_WIDTH_TILES - 2, ROOM_WIDTH_TILES - 1]:
			decor_layer.set_cell(Vector2i(x, FLOOR_ROW - 1), TILE_SOURCE_ID, ACCENT_ATLAS)


func _paint_platform(start_x: int, row: int, width: int) -> void:
	for x in range(start_x, start_x + width):
		platform_layer.set_cell(Vector2i(x, row), TILE_SOURCE_ID, PLATFORM_ATLAS)


func _apply_graphics_profile() -> void:
	var lights_on: bool = SettingsManager.is_lights_enabled()
	if canvas_modulate != null:
		canvas_modulate.color = Color(0.68, 0.6, 0.72, 1.0) if lights_on else Color(1, 1, 1, 1)
	if key_light != null:
		key_light.enabled = lights_on
		if SettingsManager.current_profile != null:
			key_light.energy = 1.45 * SettingsManager.current_profile.light_energy_scale
		var alia := get_node_or_null("World/AliaMarker") as Node2D
		if alia != null:
			key_light.global_position = alia.global_position + Vector2(0, -20)
	if fill_light != null:
		fill_light.enabled = lights_on
	if ash != null:
		ash.emitting = SettingsManager.is_particles_enabled()
		if SettingsManager.current_profile != null:
			ash.amount = max(1, int(28.0 * SettingsManager.current_profile.particle_amount_scale))
	var shaders_on: bool = SettingsManager.is_shaders_enabled()
	for layer in _haze_layers:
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
		title_label.text = LocalizationService.t("costa.room01.title")
	if hint_label != null:
		hint_label.text = LocalizationService.t("costa.room01.hint")
	_update_relic_status()


func _process(_delta: float) -> void:
	if key_light == null or not key_light.enabled:
		return
	var alia := get_node_or_null("World/AliaMarker") as Node2D
	if alia != null:
		key_light.global_position = alia.global_position + Vector2(0, -20)


func _on_graphics_profile_changed(_profile_id: String) -> void:
	_apply_graphics_profile()


func _on_relic_collected(_relic_id: String) -> void:
	_update_relic_status()


func _update_relic_status() -> void:
	if relic_status_label == null:
		return
	var save := SaveManager.read_save(0)
	var collected := "test_relic_provisional" in save.collected_relics
	relic_status_label.text = LocalizationService.t("relic.collected_yes" if collected else "relic.collected_no")