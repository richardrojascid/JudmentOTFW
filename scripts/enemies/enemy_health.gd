class_name EnemyHealth
extends Node

## Envuelve HealthComponent y aplica resistencia del arquetipo.

var stats: EnemyStats
var health: HealthComponent


func setup(owner_health: HealthComponent, owner_stats: EnemyStats) -> void:
	health = owner_health
	stats = owner_stats
	if health == null:
		return
	health.max_health = stats.max_health if stats != null else health.max_health
	health.enabled = true
	health.reset_health()


func current() -> int:
	return health.current_health if health != null else 0


func maximum() -> int:
	return health.max_health if health != null else 1


func ratio() -> float:
	if health == null or health.max_health <= 0:
		return 0.0
	return float(health.current_health) / float(health.max_health)


func apply_resisted(amount: int) -> int:
	var resisted := amount
	if stats != null and stats.resistance > 0.0:
		resisted = maxi(1, int(round(float(amount) * (1.0 - stats.resistance))))
	return resisted


func reset() -> void:
	if health != null:
		health.reset_health()
