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
		_grant_boss_reward(world_pos, parent)
		EventBus.herald_defeated.emit(world_pos)


func _grant_boss_reward(world_pos: Vector2, parent: Node) -> void:
	if parent == null or stats == null:
		return
	var profile := BossFightProfile.for_id(stats.enemy_id)
	var save := SaveManager.read_save(0)
	if profile.special_reward_id in save.collected_relics:
		return
	var pickup := BossRewardPickup.new()
	pickup.name = "BossRewardPickup"
	pickup.reward_id = profile.special_reward_id
	pickup.name_key = profile.reward_name_key
	var at := world_pos + Vector2(18, 0)
	var arena := get_tree().get_first_node_in_group("herald_arena") as HeraldArena if is_inside_tree() else null
	if arena != null and at.x > arena.arena_right - 32.0:
		# Junto a la puerta de la derecha cae hacia el interior de la arena.
		at.x = world_pos.x - 18.0
	pickup.set_meta("spawn_pos", at)
	parent.call_deferred("add_child", pickup)
