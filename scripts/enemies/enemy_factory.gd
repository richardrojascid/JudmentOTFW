class_name EnemyFactory
extends RefCounted

## Crea enemigos desde un arquetipo. Un enemigo nuevo es sobre todo configuración y gráficos.

const SCENE_PATH: String = "res://scenes/enemies/enemy_provisional.tscn"

const ARCHETYPE_TO_ID := {
	0: "condemned_soldier",
	1: "winged_devourer",
	2: "ruin_guardian",
	3: "training_dummy",
	4: "wandering_soul",
	5: "abyss_herald",
}


static func id_from_archetype(archetype: int) -> String:
	return str(ARCHETYPE_TO_ID.get(archetype, "condemned_soldier"))


static func archetype_from_id(enemy_id: String) -> int:
	for key in ARCHETYPE_TO_ID.keys():
		if str(ARCHETYPE_TO_ID[key]) == enemy_id:
			return int(key)
	return 0


static func spawn(enemy_id: String, parent: Node, position: Vector2, spawn_key: String = "") -> EnemyBase:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null or parent == null:
		return null
	var enemy := packed.instantiate() as EnemyBase
	if enemy == null:
		return null
	enemy.enemy_id = enemy_id
	enemy.archetype = archetype_from_id(enemy_id) as EnemyBase.Archetype
	var loaded := EnemyStats.for_id(enemy_id)
	enemy.stats = loaded.duplicate(true) as EnemyStats if loaded != null else EnemyStats._builtin(enemy_id)
	enemy.global_position = position
	enemy.home_position = position
	enemy.spawn_key = spawn_key if spawn_key != "" else "%s_%.0f_%.0f" % [enemy_id, position.x, position.y]
	parent.add_child(enemy)
	return enemy
