class_name CatedralAlmasSala01
extends Node2D

## Catedral de las Almas — sala 01. Escena sencilla de la Zona 2.
## Reutiliza ALIA, el HUD, la cámara y el tileset provisional de la Costa.

const TILE_SOURCE_ID: int = 0
const FLOOR_ATLAS: Vector2i = Vector2i(0, 0)
const PLATFORM_ATLAS: Vector2i = Vector2i(1, 0)
const ROOM_WIDTH_TILES: int = 80
const FLOOR_ROW: int = 20
const SCENE_PATH: String = "res://scenes/world/catedral_almas_sala01.tscn"
const SPAWN: Vector2 = Vector2(80, 304)
const PARALLAX_SCRIPT: Script = preload("res://scripts/presentation/cathedral_parallax.gd")

@onready var floor_layer: TileMapLayer = $World/FloorLayer
@onready var platform_layer: TileMapLayer = $World/PlatformLayer
@onready var follow_camera: FollowCamera = $World/FollowCamera
@onready var spawn_point: Marker2D = $World/SpawnPoint
@onready var alia: Node2D = $World/AliaMarker


func _ready() -> void:
	_ensure_tileset()
	_paint_room()
	_ensure_parallax()
	_place_alia_at_entrance()
	if follow_camera != null:
		follow_camera.set_world_limits(0, 0, ROOM_WIDTH_TILES * 16, 360)
		follow_camera.default_zoom = 1.0
		follow_camera.snap_to_target()
	# El guardado de sala corre en diferido y podría reponer una posición anterior.
	call_deferred("_place_alia_at_entrance")


## La entrada de la Zona 2 es el punto de aparición, no el inicio de la Costa.
func _place_alia_at_entrance() -> void:
	var entrance: Vector2 = SPAWN
	if spawn_point != null:
		entrance = spawn_point.global_position
	if alia != null:
		alia.global_position = entrance
		if alia is CharacterBody2D:
			(alia as CharacterBody2D).velocity = Vector2.ZERO
	if SceneRouter != null:
		SceneRouter.arrive_at_cathedral_entrance = false
	if follow_camera != null:
		follow_camera.snap_to_target()


func _ensure_parallax() -> void:
	var world: Node2D = get_node_or_null("World") as Node2D
	if world == null or world.get_node_or_null("CathedralParallax") != null:
		return
	var parallax: Node2D = PARALLAX_SCRIPT.new() as Node2D
	parallax.name = "CathedralParallax"
	world.add_child(parallax)
	world.move_child(parallax, 0)
	parallax.call("bind_camera", follow_camera)


func _ensure_tileset() -> void:
	var tileset := load("res://assets/provisional/tiles/costa_tileset_provisional.tres") as TileSet
	for layer in [floor_layer, platform_layer]:
		if layer != null and layer.tile_set == null:
			layer.tile_set = tileset


func _paint_room() -> void:
	if floor_layer == null or platform_layer == null:
		return
	floor_layer.clear()
	platform_layer.clear()
	for x in range(ROOM_WIDTH_TILES):
		floor_layer.set_cell(Vector2i(x, FLOOR_ROW), TILE_SOURCE_ID, FLOOR_ATLAS)
		floor_layer.set_cell(Vector2i(x, FLOOR_ROW + 1), TILE_SOURCE_ID, FLOOR_ATLAS)
	_paint_platform(10, 16, 6)
	_paint_platform(22, 13, 5)
	_paint_platform(34, 15, 7)
	_paint_platform(48, 12, 6)
	_paint_platform(60, 16, 5)


func _paint_platform(start_x: int, row: int, width: int) -> void:
	for x in range(start_x, start_x + width):
		platform_layer.set_cell(Vector2i(x, row), TILE_SOURCE_ID, PLATFORM_ATLAS)
