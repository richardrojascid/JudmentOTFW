class_name EnemySpawner
extends Node2D

## Punto de aparición reutilizable. El director decide cuándo instanciar.

@export var enemy_id: String = "condemned_soldier"
@export var spawn_key: String = ""
@export var auto_spawn: bool = false

var spawned: EnemyBase


func _ready() -> void:
	add_to_group("enemy_spawners")
	if spawn_key == "":
		spawn_key = "%s_%.0f_%.0f" % [enemy_id, global_position.x, global_position.y]
	if auto_spawn:
		spawn_now()


func spawn_now() -> EnemyBase:
	if spawned != null and is_instance_valid(spawned):
		return spawned
	var parent := get_parent()
	if parent == null:
		parent = self
	spawned = EnemyFactory.spawn(enemy_id, parent, global_position, spawn_key)
	return spawned


func despawn() -> void:
	if spawned != null and is_instance_valid(spawned):
		spawned.queue_free()
	spawned = null
