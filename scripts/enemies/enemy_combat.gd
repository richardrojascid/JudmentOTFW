class_name EnemyCombat
extends Node

## Ataques cuerpo a cuerpo y proyectiles. Nunca golpea sin anticipación previa.

signal attack_started(pattern: String)
signal attack_finished(pattern: String)
signal projectile_fired

var host: CharacterBody2D
var stats: EnemyStats
var hitbox: HitboxComponent
var telegraph: ColorRect
var facing: float = 1.0
var blocking: bool = false
var vulnerable: bool = false
var combo_index: int = 0
var cooldown: float = 0.0
var _active_timer: float = 0.0
var _pattern: String = "melee"
var _projectile_pool: EnemyProjectilePool


func setup(owner_body: CharacterBody2D, owner_stats: EnemyStats, owner_hitbox: HitboxComponent, owner_telegraph: ColorRect) -> void:
	host = owner_body
	stats = owner_stats
	hitbox = owner_hitbox
	telegraph = owner_telegraph
	if hitbox != null:
		hitbox.team = &"enemy"
		hitbox.set_active(false)
	_ensure_pool()


func tick(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	if _active_timer > 0.0:
		_active_timer -= delta
		if _active_timer <= 0.0:
			end_attack()


func can_attack() -> bool:
	return cooldown <= 0.0 and stats != null and not stats.is_dummy


func begin_telegraph() -> void:
	if telegraph != null:
		telegraph.visible = true
		telegraph.modulate.a = 0.8


func hide_telegraph() -> void:
	if telegraph != null:
		telegraph.visible = false


func start_attack(pattern: String, facing_sign: float) -> void:
	_pattern = pattern
	facing = facing_sign if facing_sign != 0.0 else facing
	hide_telegraph()
	attack_started.emit(pattern)
	if stats != null and stats.ranged or pattern == "bolt":
		_fire_bolt()
		vulnerable = true
		cooldown = stats.attack_cooldown_sec if stats != null else 1.2
		attack_finished.emit(pattern)
		return
	if hitbox != null:
		hitbox.damage = stats.damage if stats != null else 10
		hitbox.knockback_x = 90.0 * facing
		hitbox.stun_sec = 0.0
		hitbox.attack_kind = StringName(pattern)
		var reach := stats.attack_range if stats != null else 28.0
		var shape_node := hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var rect := shape_node.shape as RectangleShape2D
			rect.size = Vector2(maxf(24.0, reach), 18.0)
			hitbox.position = Vector2((rect.size.x * 0.5) * facing, -12.0)
		else:
			hitbox.position = Vector2(absf(hitbox.position.x) * facing, -12.0)
		if pattern == "slam":
			# El golpe anunciado cubre el cuerpo de ALIA delante del atacante, no solo el suelo.
			hitbox.position = Vector2(maxf(20.0, reach * 0.42) * facing, -12.0)
		hitbox.set_active(true)
	_active_timer = stats.attack_active_sec if stats != null else 0.18
	cooldown = stats.attack_cooldown_sec if stats != null else 1.1


func end_attack() -> void:
	if hitbox != null:
		hitbox.set_active(false)
	hide_telegraph()
	combo_index += 1
	if stats != null and combo_index >= stats.combo_hits:
		combo_index = 0
	attack_finished.emit(_pattern)


func interrupt() -> void:
	_active_timer = 0.0
	end_attack()
	blocking = false


func reset() -> void:
	interrupt()
	cooldown = 0.0
	combo_index = 0
	vulnerable = false


func wants_block() -> bool:
	if stats == null or stats.block_chance <= 0.0:
		return false
	return randf() < stats.block_chance


func _fire_bolt() -> void:
	_ensure_pool()
	if _projectile_pool == null or host == null:
		return
	var origin := host.global_position + Vector2(12.0 * facing, -12.0)
	var dir := Vector2(facing, 0.0)
	var target := host.get_tree().get_first_node_in_group("alia_marker") as Node2D
	if target != null:
		dir = (target.global_position + Vector2(0, -12) - origin).normalized()
	var dmg := stats.damage if stats != null else 10
	_projectile_pool.fire(origin, dir, dmg, host)
	projectile_fired.emit()


func _ensure_pool() -> void:
	if host == null or host.get_tree() == null:
		return
	var existing := host.get_tree().get_first_node_in_group("enemy_projectile_pool") as EnemyProjectilePool
	if existing != null:
		_projectile_pool = existing
		return
	var scene := host.get_tree().current_scene
	if scene == null:
		scene = host.get_parent()
	if scene == null:
		return
	var pool := EnemyProjectilePool.new()
	pool.name = "EnemyProjectilePool"
	scene.add_child.call_deferred(pool)
	_projectile_pool = pool
