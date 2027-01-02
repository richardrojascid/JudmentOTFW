class_name CostaApocalipsisSala01
extends Node2D

## Costa del Apocalipsis — sección 01 V0.1.3. Conserva profundidad 2.5D y añade criaturas e IA.

const TILE_SOURCE_ID: int = 0
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const PLATFORM_ATLAS: Vector2i = Vector2i(1, 0)
const ACCENT_ATLAS: Vector2i = Vector2i(2, 0)
const ROOM_WIDTH_TILES: int = 128
const FLOOR_ROW: int = 20
const SCENE_PATH: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"
## Pasado el sello, antes del límite que devolvería a ALIA al inicio de la Costa.
const CATHEDRAL_EXIT_X: float = 2024.0

@onready var floor_layer: TileMapLayer = $World/FloorLayer
@onready var platform_layer: TileMapLayer = $World/PlatformLayer
@onready var decor_layer: TileMapLayer = $World/DecorLayer
@onready var canvas_modulate: CanvasModulate = $World/CanvasModulate
@onready var key_light: PointLight2D = $World/KeyLight
@onready var fill_light: DirectionalLight2D = $World/FillLight
@onready var world_root: Node2D = $World
@onready var follow_camera: FollowCamera = $World/FollowCamera
@onready var depth_stage: DepthStage = $World/DepthStage
@onready var weather: WeatherController = $World/WeatherRig

var _encounters_started: bool = false
var _cathedral_exit_started: bool = false
var director: EncounterDirector
var herald_arena: HeraldArena


func _ready() -> void:
	if canvas_modulate != null:
		canvas_modulate.add_to_group("scene_canvas_modulate")
	_ensure_tileset()
	_paint_room_if_needed()
	_spawn_world_props()
	_spawn_suspended_souls()
	_apply_graphics_profile()
	_localize_ui()
	EventBus.graphics_profile_changed.connect(_on_graphics_profile_changed)
	EventBus.relic_collected.connect(_on_relic_collected)
	EventBus.herald_arena_changed.connect(_on_arena_changed)
	if follow_camera != null:
		follow_camera.set_world_limits(0, 0, ROOM_WIDTH_TILES * 16, 360)
		follow_camera.default_zoom = 1.0
	if weather != null:
		weather.external_atmosphere = true
		weather.apply_preset("costa_cinematic")
		_soften_weather()
	if depth_stage != null:
		depth_stage.playable_width = float(ROOM_WIDTH_TILES * 16)
	_ensure_bestiary_overlay()
	_ensure_projectile_pool()
	_ensure_judgment_decision()
	if EventBus != null and not EventBus.herald_defeated.is_connected(_on_herald_defeated_for_judgment):
		EventBus.herald_defeated.connect(_on_herald_defeated_for_judgment)
	call_deferred("_spawn_judgment_soul_if_ready")
	if App.zone2_test_active:
		call_deferred("_show_zone2_test_hint")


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
	_paint_platform(28, 10, 3)
	_paint_platform(52, 9, 3)
	_paint_platform(70, 8, 4)
	_paint_platform(96, 15, 6)
	# Arena: dos plataformas laterales y una central más alta, alcanzables con doble salto.
	_paint_platform(111, 16, 5)
	_paint_platform(115, 15, 6)
	_paint_platform(118, 16, 4)
	for x in [0, 1, ROOM_WIDTH_TILES - 2, ROOM_WIDTH_TILES - 1, 88, 89]:
		decor_layer.set_cell(Vector2i(x, FLOOR_ROW - 1), TILE_SOURCE_ID, ACCENT_ATLAS)
	decor_layer.set_cell(Vector2i(90, FLOOR_ROW - 2), TILE_SOURCE_ID, ACCENT_ATLAS)
	decor_layer.set_cell(Vector2i(124, FLOOR_ROW - 2), TILE_SOURCE_ID, ACCENT_ATLAS)


func _paint_platform(start_x: int, row: int, width: int) -> void:
	for x in range(start_x, start_x + width):
		platform_layer.set_cell(Vector2i(x, row), TILE_SOURCE_ID, PLATFORM_ATLAS)


func _spawn_world_props() -> void:
	if _encounters_started:
		return
	_encounters_started = true
	director = EncounterDirector.new()
	director.name = "EncounterDirector"
	add_child(director)
	director.setup(world_root)
	director.start_all()
	_spawn_encounter_label(Vector2(200, 250), "costa.encounter.learn")
	_spawn_encounter_label(Vector2(420, 250), "costa.encounter.ground")
	_spawn_encounter_label(Vector2(540, 140), "costa.encounter.air")
	_spawn_encounter_label(Vector2(900, 160), "costa.encounter.mixed")
	_spawn_encounter_label(Vector2(1120, 120), "costa.encounter.down")
	_spawn_encounter_label(Vector2(1380, 250), "costa.encounter.heavy")
	_instance_scene("res://scenes/interactables/respawn_point.tscn", Vector2(96, 312))
	_instance_scene("res://scenes/interactables/respawn_point.tscn", Vector2(1712, 312))
	_instance_blocked_entrance(Vector2(ROOM_WIDTH_TILES * 16 - 32, 280))
	_instance_herald_arena()


func _spawn_suspended_souls() -> void:
	var tex_path := "res://assets/provisional/v011/sprites/soul_wisp_provisional.png"
	if not ResourceLoader.exists(tex_path):
		return
	var positions: Array[Vector2] = [
		Vector2(180, 210), Vector2(360, 170), Vector2(610, 150),
		Vector2(880, 190), Vector2(1240, 160), Vector2(1720, 180),
	]
	for pos in positions:
		var soul := Sprite2D.new()
		soul.texture = load(tex_path)
		soul.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		soul.position = pos
		soul.z_index = 3
		soul.set_meta("base_y", pos.y)
		world_root.add_child(soul)
		soul.add_to_group("suspended_souls")


func _spawn_encounter_label(pos: Vector2, key: String) -> void:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_color_override("font_color", Color(0.9, 0.82, 0.62, 0.9))
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.9))
	label.text = LocalizationService.t(key)
	label.add_to_group("arena_world_labels")
	world_root.add_child(label)


func _instance_scene(path: String, pos: Vector2) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var node := packed.instantiate() as Node2D
	node.global_position = pos
	world_root.add_child(node)


func _instance_blocked_entrance(pos: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "BlockedEntrance"
	body.global_position = pos
	body.set_script(load("res://scripts/world/blocked_entrance.gd"))
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 80)
	shape.shape = rect
	shape.position = Vector2(0, -40)
	body.add_child(shape)
	# Cierra el hueco entre la puerta y el suelo, desde el borde del muro de la arena.
	var gap := CollisionShape2D.new()
	gap.name = "LowerSeal"
	var gap_rect := RectangleShape2D.new()
	var floor_y: float = FLOOR_ROW * 16.0
	var seal_left: float = 2010.0
	var seal_right: float = ROOM_WIDTH_TILES * 16.0
	gap_rect.size = Vector2(seal_right - seal_left, floor_y - pos.y)
	gap.shape = gap_rect
	gap.position = Vector2((seal_left + seal_right) * 0.5, (floor_y + pos.y) * 0.5) - pos
	body.add_child(gap)
	var label := Label.new()
	label.name = "HintLabel"
	# El sello queda junto al borde derecho. El aviso se ancla a la izquierda de la puerta para que el texto entero quepa.
	label.position = Vector2(-168, -108)
	label.custom_minimum_size = Vector2(156, 44)
	label.size = Vector2(156, 48)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 7)
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.92))
	label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 1))
	body.add_child(label)
	label.add_to_group("arena_world_labels")
	world_root.add_child(body)


func _instance_herald_arena() -> void:
	herald_arena = HeraldArena.new()
	herald_arena.name = "HeraldArena"
	herald_arena.checkpoint_position = Vector2(1712, 312)
	world_root.add_child(herald_arena)
	var marker := Node2D.new()
	marker.name = "BossZoneMarker"
	marker.global_position = Vector2(ROOM_WIDTH_TILES * 16 - 160, 260)
	marker.set_script(load("res://scripts/world/boss_zone_marker.gd"))
	var label := Label.new()
	label.name = "Label"
	label.position = Vector2(-52, -40)
	label.add_theme_font_size_override("font_size", 7)
	marker.add_child(label)
	label.add_to_group("arena_world_labels")
	world_root.add_child(marker)


func _ensure_projectile_pool() -> void:
	if get_tree().get_first_node_in_group("enemy_projectile_pool") != null:
		return
	var pool := EnemyProjectilePool.new()
	pool.name = "EnemyProjectilePool"
	add_child(pool)


func _ensure_bestiary_overlay() -> void:
	if get_node_or_null("BestiaryOverlay") != null:
		return
	var overlay := BestiaryOverlay.new()
	overlay.name = "BestiaryOverlay"
	add_child(overlay)


func _apply_graphics_profile() -> void:
	var lights_on: bool = SettingsManager.is_lights_enabled()
	if canvas_modulate != null and weather == null:
		canvas_modulate.color = Color(0.62, 0.56, 0.7, 1.0) if lights_on else Color(1, 1, 1, 1)
	if key_light != null:
		key_light.enabled = lights_on
		if SettingsManager.current_profile != null:
			key_light.energy = 1.45 * SettingsManager.current_profile.light_energy_scale
		var alia := get_node_or_null("World/AliaMarker") as Node2D
		if alia != null:
			key_light.global_position = alia.global_position + Vector2(0, -20)
	if fill_light != null:
		fill_light.enabled = lights_on
		if SettingsManager.is_shadows_enabled():
			fill_light.shadow_enabled = true
		else:
			fill_light.shadow_enabled = false


func _show_zone2_test_hint() -> void:
	if get_node_or_null("UI/Zone2TestHint") != null:
		return
	var hint := Label.new()
	hint.name = "Zone2TestHint"
	hint.text = LocalizationService.t("world.zone2_test")
	hint.position = Vector2(70, 42)
	hint.size = Vector2(500, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55, 1.0))
	hint.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.05, 1.0))
	hint.add_theme_constant_override("outline_size", 4)
	var ui := get_node_or_null("UI")
	if ui != null:
		ui.add_child(hint)
	else:
		add_child(hint)


func _localize_ui() -> void:
	var title := get_node_or_null("UI/TitleLabel") as Label
	var hint := get_node_or_null("UI/HintLabel") as Label
	if title != null:
		title.text = LocalizationService.t("costa.room01.title")
	if hint != null:
		hint.text = LocalizationService.t("costa.v016.hint")
	for label: Label in [title, hint]:
		if label != null:
			label.add_theme_constant_override("outline_size", 4)
			label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08, 0.9))


func _process(delta: float) -> void:
	if key_light != null and key_light.enabled:
		var alia := get_node_or_null("World/AliaMarker") as Node2D
		if alia != null:
			key_light.global_position = alia.global_position + Vector2(0, -20)
	var t := Time.get_ticks_msec() * 0.002
	for soul in get_tree().get_nodes_in_group("suspended_souls"):
		if soul is Node2D:
			var base_y := float((soul as Node2D).get_meta("base_y", (soul as Node2D).position.y))
			(soul as Node2D).position.y = base_y + sin(t + (soul as Node2D).position.x * 0.01) * 6.0
	if weather != null and not SettingsManager.is_postprocess_enabled():
		pass
	elif canvas_modulate != null and SettingsManager.is_postprocess_enabled():
		canvas_modulate.color = canvas_modulate.color.lerp(Color(0.64, 0.7, 0.84, 1.0), delta * 0.4)
	_update_cathedral_exit()


## Tras el Heraldo y el cristal, el sello abierto deja pasar a la Catedral.
func _cathedral_exit_ready() -> bool:
	var save: SaveGameData = SaveManager.read_save(0)
	return save.herald_defeated and save.crystal_collected and save.seal_opened


func _update_cathedral_exit() -> void:
	if _cathedral_exit_started or not _cathedral_exit_ready():
		return
	_release_zone2_guard()
	var alia: Node2D = get_node_or_null("World/AliaMarker") as Node2D
	if alia == null or alia.global_position.x < CATHEDRAL_EXIT_X:
		return
	_cathedral_exit_started = true
	# Evita que el guardado de salida reescriba la Costa como destino.
	for node: Node in get_tree().get_nodes_in_group("room_save_controller"):
		node.set("saving_enabled", false)
	SceneRouter.enter_cathedral()


func _release_zone2_guard() -> void:
	if world_root == null:
		return
	var guard: StaticBody2D = world_root.get_node_or_null("Zone2Guard") as StaticBody2D
	if guard == null:
		return
	guard.collision_layer = 0
	guard.collision_mask = 0
	for child: Node in guard.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred("disabled", true)


func _on_graphics_profile_changed(_profile_id: String) -> void:
	_apply_graphics_profile()


func _on_relic_collected(_relic_id: String) -> void:
	pass


func _ensure_judgment_decision() -> void:
	if get_node_or_null("JudgmentDecisionPanel") != null:
		return
	var panel := JudgmentDecisionPanel.new()
	panel.name = "JudgmentDecisionPanel"
	add_child(panel)


func _on_herald_defeated_for_judgment(_pos: Vector2) -> void:
	call_deferred("_spawn_judgment_soul_if_ready")


func _spawn_judgment_soul_if_ready() -> void:
	if JudgmentSystem == null or not JudgmentSystem.can_use_soul("costa_herald_soul"):
		return
	var save := SaveManager.read_save(0)
	if not save.herald_defeated:
		return
	if world_root != null and world_root.get_node_or_null("JudgmentSoulEncounter") != null:
		return
	var soul := JudgmentSoulEncounter.new()
	soul.name = "JudgmentSoulEncounter"
	soul.soul_id = "costa_herald_soul"
	if world_root != null:
		world_root.add_child(soul)
	soul.global_position = Vector2(1984, 292)


## Durante el combate los rótulos del mundo no se cruzan sobre el Heraldo.
func _on_arena_changed(active: bool) -> void:
	for node: Node in get_tree().get_nodes_in_group("arena_world_labels"):
		(node as CanvasItem).visible = not active
	if follow_camera != null:
		if active:
			follow_camera.begin_combat()
		elif follow_camera.current_framing() == &"boss" or follow_camera.camera_mode == FollowCamera.MODE_COMBAT:
			follow_camera.begin_victory()


## Lluvia más fina y almas tenues para no competir con el escenario.
func _soften_weather() -> void:
	if weather.rain_particles != null:
		weather.rain_particles.modulate = Color(0.8, 0.9, 1.0, 0.45)
		weather.rain_particles.position.y = -200.0
	if weather.ash_particles != null:
		weather.ash_particles.modulate = Color(0.7, 0.75, 0.9, 0.35)
	if weather.soul_particles != null:
		weather.soul_particles.modulate = Color(1, 1, 1, 0.3)
	for soul: Node in get_tree().get_nodes_in_group("suspended_souls"):
		(soul as CanvasItem).modulate = Color(0.8, 0.9, 1.0, 0.35)
		(soul as Node2D).scale = Vector2(0.7, 0.7)
