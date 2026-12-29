class_name GraphicsLab
extends Node2D

## Laboratorio gráfico V0.1.1: ALIA, enemigos, luces, shaders, clima, parallax y VFX.

@onready var weather: WeatherController = $World/WeatherRig
@onready var status_label: Label = $UI/StatusLabel
@onready var alia: AliaMarker = $World/AliaMarker
@onready var presentation: AliaPresentation = $World/AliaMarker/AliaPresentation

var _weather_index: int = 5
var _appearance_index: int = 0


func _ready() -> void:
	_paint_lab_floor()
	var modulate := get_node_or_null("World/CanvasModulate") as CanvasModulate
	if modulate != null:
		modulate.add_to_group("scene_canvas_modulate")
	_spawn_lab_enemy()
	_refresh_status()
	EventBus.graphics_profile_changed.connect(_on_profile)
	if weather != null:
		weather.set_mode(WeatherController.Mode.STORM)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		match key.physical_keycode:
			KEY_1:
				_cycle_weather()
			KEY_2:
				_cycle_appearance()
			KEY_3:
				_burst_vfx()
			KEY_4:
				_toggle_profile()
			KEY_5:
				_toggle_shaders()
			KEY_F6:
				SceneRouter.change_scene("res://scenes/world/costa_apocalipsis_sala01.tscn")
	_refresh_status()


func _cycle_weather() -> void:
	if weather == null:
		return
	_weather_index = (_weather_index + 1) % 7
	weather.set_mode(_weather_index as WeatherController.Mode)
	_refresh_status()


func _cycle_appearance() -> void:
	if presentation == null:
		return
	_appearance_index = (_appearance_index + 1) % 3
	presentation.set_appearance(_appearance_index as AliaPresentation.Appearance)
	_refresh_status()


func _burst_vfx() -> void:
	if CombatVfx == null or alia == null:
		return
	CombatVfx.spawn_impact(alia.global_position + Vector2(16, -16))
	CombatVfx.spawn_block(alia.global_position + Vector2(-12, -12))
	CombatVfx.spawn_counter(alia.global_position + Vector2(20, -20))
	CombatVfx.spawn_vanish(alia.global_position + Vector2(48, -8))


func _toggle_profile() -> void:
	var order := ["low", "medium", "high"]
	var idx := order.find(SettingsManager.current_profile_id)
	SettingsManager.apply_profile(order[(idx + 1) % order.size()])
	_refresh_status()


func _toggle_shaders() -> void:
	if SettingsManager.current_profile == null:
		return
	SettingsManager.current_profile.enable_shaders = not SettingsManager.current_profile.enable_shaders
	EventBus.graphics_profile_changed.emit(SettingsManager.current_profile_id)
	_refresh_status()


func _spawn_lab_enemy() -> void:
	var packed := load("res://scenes/enemies/enemy_provisional.tscn") as PackedScene
	if packed == null:
		return
	var enemy := packed.instantiate() as EnemyBase
	enemy.archetype = EnemyBase.Archetype.CONDEMNED_SOLDIER
	enemy.global_position = Vector2(280, 304)
	enemy.home_position = enemy.global_position
	$World.add_child(enemy)


func _refresh_status() -> void:
	if status_label == null:
		return
	var weather_name := weather.mode_name() if weather != null else "?"
	var appear := presentation.appearance_name() if presentation != null else "?"
	var visual := presentation.visual_state() if presentation != null else "?"
	status_label.text = "Lab 1=clima(%s) 2=apariencia(%s/%s) 3=VFX 4=perfil(%s) 5=shaders F6=Costa" % [
		weather_name, appear, visual, SettingsManager.current_profile_id
	]


func _on_profile(_id: String) -> void:
	_refresh_status()


func _paint_lab_floor() -> void:
	var floor_layer := get_node_or_null("World/FloorLayer") as TileMapLayer
	var platform_layer := get_node_or_null("World/PlatformLayer") as TileMapLayer
	if floor_layer == null:
		return
	if floor_layer.tile_set == null:
		floor_layer.tile_set = load("res://assets/provisional/tiles/costa_tileset_provisional.tres")
	if platform_layer != null and platform_layer.tile_set == null:
		platform_layer.tile_set = floor_layer.tile_set
	for x in range(80):
		floor_layer.set_cell(Vector2i(x, 20), 0, Vector2i(0, 0))
		floor_layer.set_cell(Vector2i(x, 21), 0, Vector2i(0, 0))
	if platform_layer != null:
		for x in range(10, 16):
			platform_layer.set_cell(Vector2i(x, 16), 0, Vector2i(1, 0))
		for x in range(22, 28):
			platform_layer.set_cell(Vector2i(x, 13), 0, Vector2i(1, 0))

