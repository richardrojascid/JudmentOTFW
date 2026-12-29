class_name CostaApocalipsisSala01
extends Node2D

## Costa del Apocalipsis — sección explorables V0.1.0 (modular, arte sustituible).

const TILE_SOURCE_ID: int = 0
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const PLATFORM_ATLAS: Vector2i = Vector2i(1, 0)
const ACCENT_ATLAS: Vector2i = Vector2i(2, 0)
const ROOM_WIDTH_TILES: int = 96
const FLOOR_ROW: int = 20
const SCENE_PATH: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"

@onready var floor_layer: TileMapLayer = $World/FloorLayer
@onready var platform_layer: TileMapLayer = $World/PlatformLayer
@onready var decor_layer: TileMapLayer = $World/DecorLayer
@onready var canvas_modulate: CanvasModulate = $World/CanvasModulate
@onready var key_light: PointLight2D = $World/KeyLight
@onready var fill_light: DirectionalLight2D = $World/FillLight
@onready var ash: GPUParticles2D = $World/AshParticles
@onready var world_root: Node2D = $World
@onready var follow_camera: FollowCamera = $World/FollowCamera

var _haze_layers: Array[Parallax2D] = []
var _enemies_spawned: bool = false


func _ready() -> void:
	_collect_parallax()
	_ensure_tileset()
	_paint_room_if_needed()
	_spawn_world_props()
	_apply_graphics_profile()
	_localize_ui()
	EventBus.graphics_profile_changed.connect(_on_graphics_profile_changed)
	EventBus.relic_collected.connect(_on_relic_collected)
	if follow_camera != null:
		follow_camera.world_limit_right = ROOM_WIDTH_TILES * 16
		follow_camera.default_zoom = 1.0


func _collect_parallax() -> void:
	_haze_layers.clear()
	for child in $World/Backgrounds.get_children():
		if child is Parallax2D:
			_haze_layers.append(child)
			child.repeat_size.x = maxf(child.repeat_size.x, float(ROOM_WIDTH_TILES * 16))


func _ensure_tileset() -> void:
	var tileset := load("res://assets/provisional/tiles/costa_tileset_provisional.tres") as TileSet
	for layer in [floor_layer, platform_layer, decor_layer]:
		if layer != null and layer.tile_set == null:
			layer.tile_set = tileset


func _paint_room_if_needed() -> void:
	floor_layer.clear()
	platform_layer.clear()
	decor_layer.clear()
	for x in range(ROOM_WIDTH_TILES):
		floor_layer.set_cell(Vector2i(x, FLOOR_ROW), TILE_SOURCE_ID, FLOOR_ATLAS)
		floor_layer.set_cell(Vector2i(x, FLOOR_ROW + 1), TILE_SOURCE_ID, FLOOR_ATLAS)
	# Ruinas costeras — plataformas modulares
	_paint_platform(4, 17, 6)
	_paint_platform(14, 14, 5)
	_paint_platform(22, 16, 6)
	_paint_platform(32, 13, 5)
	_paint_platform(40, 15, 4)
	_paint_platform(48, 12, 7)
	_paint_platform(58, 15, 5)
	_paint_platform(66, 11, 6)
	_paint_platform(74, 14, 8)
	_paint_platform(84, 16, 5)
	# Rutas verticales
	_paint_platform(28, 10, 3)
	_paint_platform(52, 9, 3)
	_paint_platform(70, 8, 4)
	# Obstáculos / acentos
	for x in [0, 1, ROOM_WIDTH_TILES - 2, ROOM_WIDTH_TILES - 1, 88, 89]:
		decor_layer.set_cell(Vector2i(x, FLOOR_ROW - 1), TILE_SOURCE_ID, ACCENT_ATLAS)
	decor_layer.set_cell(Vector2i(90, FLOOR_ROW - 2), TILE_SOURCE_ID, ACCENT_ATLAS)


func _paint_platform(start_x: int, row: int, width: int) -> void:
	for x in range(start_x, start_x + width):
		platform_layer.set_cell(Vector2i(x, row), TILE_SOURCE_ID, PLATFORM_ATLAS)


func _spawn_world_props() -> void:
	if _enemies_spawned:
		return
	_enemies_spawned = true
	_spawn_enemy(EnemyBase.Archetype.CONDEMNED_SOLDIER, Vector2(260, 304), "res://assets/provisional/sprites/enemy_soldier_provisional.png")
	_spawn_enemy(EnemyBase.Archetype.CONDEMNED_SOLDIER, Vector2(420, 304), "res://assets/provisional/sprites/enemy_soldier_provisional.png")
	_spawn_enemy(EnemyBase.Archetype.WINGED_CREATURE, Vector2(540, 180), "res://assets/provisional/sprites/enemy_winged_provisional.png")
	_spawn_enemy(EnemyBase.Archetype.CORRUPT_GUARDIAN, Vector2(760, 304), "res://assets/provisional/sprites/enemy_guardian_provisional.png")
	_instance_scene("res://scenes/interactables/respawn_point.tscn", Vector2(96, 312))
	_instance_blocked_entrance(Vector2(ROOM_WIDTH_TILES * 16 - 32, 280))
	_instance_boss_zone(Vector2(ROOM_WIDTH_TILES * 16 - 120, 260))


func _spawn_enemy(arch: EnemyBase.Archetype, pos: Vector2, texture_path: String) -> void:
	var packed := load("res://scenes/enemies/enemy_provisional.tscn") as PackedScene
	if packed == null:
		return
	var enemy := packed.instantiate() as EnemyBase
	enemy.archetype = arch
	enemy.global_position = pos
	enemy.home_position = pos
	var sprite := enemy.get_node_or_null("Sprite2D") as Sprite2D
	if sprite != null and ResourceLoader.exists(texture_path):
		sprite.texture = load(texture_path)
	world_root.add_child(enemy)


func _instance_scene(path: String, pos: Vector2) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var node := packed.instantiate() as Node2D
	node.global_position = pos
	world_root.add_child(node)


func _instance_blocked_entrance(pos: Vector2) -> void:
	var body := StaticBody2D.new()
	body.global_position = pos
	body.set_script(load("res://scripts/world/blocked_entrance.gd"))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 80)
	shape.shape = rect
	shape.position = Vector2(0, -40)
	body.add_child(shape)
	var label := Label.new()
	label.name = "HintLabel"
	label.position = Vector2(-40, -72)
	label.add_theme_font_size_override("font_size", 7)
	body.add_child(label)
	world_root.add_child(body)


func _instance_boss_zone(pos: Vector2) -> void:
	var marker := Node2D.new()
	marker.global_position = pos
	marker.set_script(load("res://scripts/world/boss_zone_marker.gd"))
	var label := Label.new()
	label.name = "Label"
	label.position = Vector2(-52, -40)
	label.add_theme_font_size_override("font_size", 7)
	marker.add_child(label)
	var area := ColorRect.new()
	area.color = Color(0.45, 0.1, 0.15, 0.25)
	area.size = Vector2(96, 64)
	area.position = Vector2(-48, -56)
	marker.add_child(area)
	world_root.add_child(marker)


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
	var title := get_node_or_null("UI/TitleLabel") as Label
	var hint := get_node_or_null("UI/HintLabel") as Label
	if title != null:
		title.text = LocalizationService.t("costa.room01.title")
	if hint != null:
		hint.text = LocalizationService.t("costa.v010.hint")


func _process(_delta: float) -> void:
	if key_light == null or not key_light.enabled:
		return
	var alia := get_node_or_null("World/AliaMarker") as Node2D
	if alia != null:
		key_light.global_position = alia.global_position + Vector2(0, -20)


func _on_graphics_profile_changed(_profile_id: String) -> void:
	_apply_graphics_profile()


func _on_relic_collected(_relic_id: String) -> void:
	pass