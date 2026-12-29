class_name CombatLab
extends Node2D

## Laboratorio de combate V0.1.2. Fuera de la experiencia comercial.
## Teclas: R reinicio, H hitboxes, F7 transformación, F3 diagnóstico.

const TILE_SOURCE_ID: int = 0
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const PLATFORM_ATLAS: Vector2i = Vector2i(1, 0)
const ROOM_WIDTH_TILES: int = 64
const FLOOR_ROW: int = 20

@onready var floor_layer: TileMapLayer = $World/FloorLayer
@onready var platform_layer: TileMapLayer = $World/PlatformLayer
@onready var world_root: Node2D = $World
@onready var alia: AliaMarker = $World/AliaMarker
@onready var status_label: Label = $UI/StatusLabel
@onready var inspector_label: Label = $UI/InspectorLabel
@onready var damage_label: Label = $UI/DamageLabel
@onready var combo_label: Label = $UI/ComboLabel
@onready var fps_label: Label = $UI/FpsLabel

var _damage_total: int = 0
var _combo_count: int = 0
var _show_hitboxes: bool = false
var _hitbox_debug: Node2D
var _spawned: bool = false


func _ready() -> void:
	_ensure_tileset()
	_paint_lab()
	_spawn_targets()
	_connect_combat()
	_refresh_ui()
	EventBus.combat_hit_landed.connect(_on_hit_landed)
	EventBus.combo_changed.connect(_on_combo)
	EventBus.player_died.connect(_on_player_died)
	print("[CombatLab] listo. R reinicio, H hitboxes, F7 transformación")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		match key.physical_keycode:
			KEY_R:
				get_tree().reload_current_scene()
			KEY_H:
				_show_hitboxes = not _show_hitboxes
				_refresh_ui()
			KEY_F7:
				if alia != null and alia.transformation != null:
					alia.transformation.cycle_form()
				_refresh_ui()
			KEY_F6:
				SceneRouter.change_scene("res://scenes/world/costa_apocalipsis_sala01.tscn")


func _process(_delta: float) -> void:
	_refresh_ui()
	_update_hitbox_debug()


func _ensure_tileset() -> void:
	var tileset := load("res://assets/provisional/tiles/costa_tileset_provisional.tres") as TileSet
	for layer in [floor_layer, platform_layer]:
		if layer != null and layer.tile_set == null:
			layer.tile_set = tileset


func _paint_lab() -> void:
	if floor_layer == null:
		return
	floor_layer.clear()
	platform_layer.clear()
	for x in range(ROOM_WIDTH_TILES):
		floor_layer.set_cell(Vector2i(x, FLOOR_ROW), TILE_SOURCE_ID, FLOOR_ATLAS)
		floor_layer.set_cell(Vector2i(x, FLOOR_ROW + 1), TILE_SOURCE_ID, FLOOR_ATLAS)
	_paint_platform(8, 16, 6)
	_paint_platform(18, 13, 7)
	_paint_platform(30, 15, 5)
	_paint_platform(40, 11, 6)
	_paint_platform(50, 14, 8)


func _paint_platform(start_x: int, row: int, width: int) -> void:
	for x in range(start_x, start_x + width):
		platform_layer.set_cell(Vector2i(x, row), TILE_SOURCE_ID, PLATFORM_ATLAS)


func _spawn_targets() -> void:
	if _spawned:
		return
	_spawned = true
	_spawn_enemy(EnemyBase.Archetype.TRAINING_DUMMY, Vector2(180, 304), "res://assets/provisional/v012/sprites/training_dummy_provisional.png")
	_spawn_enemy(EnemyBase.Archetype.CONDEMNED_SOLDIER, Vector2(280, 304), "res://assets/provisional/sprites/enemy_soldier_provisional.png")
	_spawn_enemy(EnemyBase.Archetype.WINGED_CREATURE, Vector2(420, 170), "res://assets/provisional/sprites/enemy_winged_provisional.png")
	_spawn_enemy(EnemyBase.Archetype.CORRUPT_GUARDIAN, Vector2(560, 304), "res://assets/provisional/sprites/enemy_guardian_provisional.png")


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
	var damageable := enemy.get_node_or_null("Damageable") as Damageable
	if damageable != null:
		damageable.damaged.connect(_on_enemy_damaged)


func _connect_combat() -> void:
	if alia == null or alia.combat == null:
		return
	alia.combat.combo_updated.connect(_on_combo)


func _on_enemy_damaged(amount: int, _team: StringName) -> void:
	_damage_total += amount
	_refresh_ui()


func _on_hit_landed(_pos: Vector2, team: StringName) -> void:
	if team == &"player":
		_refresh_ui()


func _on_combo(index: int) -> void:
	_combo_count = index
	_refresh_ui()


func _on_player_died() -> void:
	_refresh_ui()


func _refresh_ui() -> void:
	if fps_label != null:
		fps_label.text = "FPS %d" % Engine.get_frames_per_second()
	if damage_label != null:
		damage_label.text = LocalizationService.t("lab.damage") % _damage_total
	if combo_label != null:
		combo_label.text = LocalizationService.t("lab.combo") % _combo_count
	if inspector_label != null and alia != null:
		inspector_label.text = alia.get_debug_state()
	if status_label != null:
		var form := "?"
		if alia != null and alia.transformation != null:
			form = alia.transformation.form_name()
		status_label.text = "CombatLab  R reinicio  H hitboxes:%s  F7 forma:%s  F6 Costa" % [
			"on" if _show_hitboxes else "off", form
		]


func _update_hitbox_debug() -> void:
	if _hitbox_debug == null:
		_hitbox_debug = Node2D.new()
		_hitbox_debug.name = "HitboxDebug"
		_hitbox_debug.z_index = 30
		add_child(_hitbox_debug)
	for child in _hitbox_debug.get_children():
		child.queue_free()
	if not _show_hitboxes:
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		_draw_area_box(node.get_node_or_null("HurtboxComponent") as Area2D, Color(0.2, 0.9, 0.4, 0.35))
		_draw_area_box(node.get_node_or_null("AttackHitbox") as Area2D, Color(0.95, 0.25, 0.2, 0.4))
	if alia != null:
		_draw_area_box(alia.get_node_or_null("HurtboxComponent") as Area2D, Color(0.3, 0.7, 1.0, 0.35))
		var combat := alia.get_node_or_null("AliaCombat")
		if combat != null:
			var boxes := combat.get_node_or_null("AttackHitboxes")
			if boxes != null:
				for child in boxes.get_children():
					_draw_area_box(child as Area2D, Color(1.0, 0.85, 0.3, 0.4))


func _draw_area_box(area: Area2D, color: Color) -> void:
	if area == null or _hitbox_debug == null:
		return
	var shape_node := area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null:
		shape_node = area.get_node_or_null("HurtboxShape") as CollisionShape2D
	if shape_node == null or shape_node.shape == null:
		return
	var rect := ColorRect.new()
	rect.color = color
	var size := Vector2(16, 16)
	if shape_node.shape is RectangleShape2D:
		size = (shape_node.shape as RectangleShape2D).size
	rect.size = size
	rect.global_position = area.global_position + shape_node.position - size * 0.5
	if area is HitboxComponent and not (area as HitboxComponent).active:
		rect.color.a *= 0.35
	_hitbox_debug.add_child(rect)
