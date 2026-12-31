class_name EnemySensors
extends Node

## Detección, línea de visión, bordes y zona de persecución.

var host: CharacterBody2D
var stats: EnemyStats
var home: Vector2 = Vector2.ZERO
var target: Node2D
var can_see_target: bool = false
var distance_to_target: float = 9999.0
var at_ledge: bool = false
var at_wall: bool = false
var outside_zone: bool = false
var zone_min_x: float = -INF
var zone_max_x: float = INF


func setup(owner_body: CharacterBody2D, owner_stats: EnemyStats, home_pos: Vector2) -> void:
	host = owner_body
	stats = owner_stats
	home = home_pos


func tick() -> void:
	target = host.get_tree().get_first_node_in_group("alia_marker") as Node2D
	distance_to_target = 9999.0
	can_see_target = false
	if target != null:
		distance_to_target = host.global_position.distance_to(target.global_position)
		can_see_target = _has_line_of_sight()
	at_wall = host.is_on_wall()
	at_ledge = _detect_ledge()
	var limit := stats.chase_limit if stats != null else 180.0
	outside_zone = absf(host.global_position.x - home.x) > limit + 8.0
	if target != null and absf(target.global_position.x - home.x) > limit + 24.0:
		outside_zone = true
	if target != null and target.global_position.x < zone_min_x:
		outside_zone = true
	if target != null and target.global_position.x > zone_max_x:
		outside_zone = true
	if host != null and host.global_position.x > zone_max_x:
		outside_zone = true


func in_detect_range() -> bool:
	if stats == null or target == null:
		return false
	if stats.flying:
		var dx := absf(target.global_position.x - host.global_position.x)
		var dy := absf(target.global_position.y - host.global_position.y)
		return dx <= stats.detect_radius and dy <= stats.detect_radius * 1.2 and can_see_target
	return distance_to_target <= stats.detect_radius and can_see_target


func in_attack_range() -> bool:
	if stats == null or target == null:
		return false
	if stats.flying:
		var dx := absf(target.global_position.x - host.global_position.x)
		var dy := absf(target.global_position.y - host.global_position.y)
		var vertical_limit := 150.0 if stats.ranged else 56.0
		var horizontal_limit := stats.attack_range + (18.0 if not stats.ranged else 8.0)
		return dx <= horizontal_limit and dy <= vertical_limit
	return distance_to_target <= engage_distance()


func engage_distance() -> float:
	return stats.engage_range if stats.engage_range > 0.0 else stats.attack_range


## Suelo bajo un punto. Devuelve Vector2.INF si no hay.
func ground_below(at: Vector2, depth: float = 40.0) -> Vector2:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(at, at + Vector2(0, depth))
	query.collision_mask = 1
	query.exclude = [host.get_rid()]
	var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(query)
	return Vector2.INF if hit.is_empty() else hit["position"]


func facing_to_target() -> float:
	if target == null:
		return 1.0
	var dir := signf(target.global_position.x - host.global_position.x)
	return dir if dir != 0.0 else 1.0


func _has_line_of_sight() -> bool:
	if stats != null and (not stats.uses_line_of_sight or stats.flying or stats.is_miniboss):
		return true
	if target == null or host.get_world_2d() == null:
		return false
	var space := host.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(host.global_position + Vector2(0, -12), target.global_position + Vector2(0, -12))
	query.collision_mask = 1
	query.exclude = [host.get_rid()]
	var hit := space.intersect_ray(query)
	return hit.is_empty()


func _detect_ledge() -> bool:
	if stats != null and stats.flying:
		return false
	if host.get_world_2d() == null:
		return false
	var facing := 1.0
	if host.has_method("get_facing_sign"):
		facing = float(host.call("get_facing_sign"))
	# El rayo nace por encima de los pies: si empieza dentro del suelo no lo detecta.
	var origin := host.global_position + Vector2(10.0 * facing, -8.0)
	var space := host.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0, 38))
	query.collision_mask = 1
	query.exclude = [host.get_rid()]
	var hit := space.intersect_ray(query)
	return hit.is_empty() and host.is_on_floor()
