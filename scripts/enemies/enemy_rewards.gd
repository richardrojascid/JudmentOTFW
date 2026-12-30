class_name EnemyRewards
extends Node

## Entrega almas y registra derrota en el bestiario.

var stats: EnemyStats
var enemy_id: String = ""


func setup(owner_stats: EnemyStats) -> void:
	stats = owner_stats
	if stats != null:
		enemy_id = stats.enemy_id


func grant(world_pos: Vector2, parent: Node) -> void:
	if stats == null:
		return
	if Bestiary != null:
		Bestiary.record_defeat(enemy_id)
	if stats.soul_drop <= 0:
		return
	var scene := load("res://scenes/interactables/soul_pickup.tscn") as PackedScene
	if scene == null or parent == null:
		return
	var pickup := scene.instantiate() as Node2D
	pickup.set("soul_amount", stats.soul_drop)
	pickup.set_meta("spawn_pos", world_pos)
	# add_child dentro de area_entered cambia shapes durante el flush de física.
	# El padre sobrevive a la muerte del enemigo; el propio nodo de recompensas no.
	parent.call_deferred("add_child", pickup)
	if stats.is_miniboss:
		EventBus.herald_defeated.emit(world_pos)
