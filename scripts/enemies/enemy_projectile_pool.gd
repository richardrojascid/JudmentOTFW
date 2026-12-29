class_name EnemyProjectilePool
extends Node2D

## Pool fijo de proyectiles mágicos. Evita instanciar y liberar en cada disparo.

const POOL_SIZE: int = 16

var _bolts: Array[EnemyProjectile] = []


func _ready() -> void:
	add_to_group("enemy_projectile_pool")
	for _i in range(POOL_SIZE):
		var bolt := EnemyProjectile.new()
		add_child(bolt)
		bolt.deactivate()
		_bolts.append(bolt)


func fire(origin: Vector2, direction: Vector2, damage: int, _source: Node) -> EnemyProjectile:
	for bolt in _bolts:
		if not bolt.active_bolt:
			bolt.launch(origin, direction, damage)
			return bolt
	var recycled := _bolts[0]
	recycled.launch(origin, direction, damage)
	return recycled


func active_count() -> int:
	var count := 0
	for bolt in _bolts:
		if bolt.active_bolt:
			count += 1
	return count


func reset_all() -> void:
	for bolt in _bolts:
		bolt.deactivate()
