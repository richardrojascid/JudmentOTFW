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
var announced_pattern: String = ""
var boss_profile: BossFightProfile
var telegraph_view: BossTelegraphView
var telegraph_mark: EnemyAttackVfx
var _active_timer: float = 0.0
var _pattern: String = "melee"
var _projectile_pool: EnemyProjectilePool
var _boss_phase: int = 1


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
	if telegraph_view != null and announced_pattern != "" and telegraph != null and telegraph.visible:
		telegraph_view.facing = facing
		telegraph_view.queue_redraw()
	if _active_timer > 0.0:
		_active_timer -= delta
		if _active_timer <= 0.0:
			end_attack()


## Coloca la hitbox inactiva delante del enemigo. No mueve un golpe ya en curso.
func align_idle_hitbox(facing_sign: float) -> void:
	if facing_sign == 0.0 or _active_timer > 0.0:
		return
	facing = signf(facing_sign)
	if hitbox == null or hitbox.active:
		return
	if hitbox.position.x != 0.0:
		hitbox.position.x = absf(hitbox.position.x) * facing
	hitbox.knockback_x = absf(hitbox.knockback_x) * facing


func can_attack() -> bool:
	return cooldown <= 0.0 and stats != null and not stats.is_dummy


func begin_telegraph() -> void:
	if telegraph != null:
		telegraph.visible = true
		telegraph.modulate.a = 0.8
		if telegraph_mark != null:
			# La marca dibujada sustituye a la barra; el nodo conserva el estado.
			telegraph.self_modulate.a = 0.0
	if telegraph_view != null and announced_pattern != "":
		var reach := boss_profile.melee_reach if boss_profile != null else 72.0
		var radius := boss_profile.area_radius if boss_profile != null else 86.0
		telegraph_view.show_pattern(announced_pattern, _boss_phase, facing, reach, radius)


func announce_pattern(pattern: String, phase: int, facing_sign: float) -> void:
	announced_pattern = pattern
	_boss_phase = phase
	facing = facing_sign if facing_sign != 0.0 else facing


func hide_telegraph() -> void:
	if telegraph != null:
		telegraph.visible = false
	if telegraph_view != null:
		telegraph_view.hide_marks()


func start_attack(pattern: String, facing_sign: float) -> void:
	_pattern = pattern
	facing = facing_sign if facing_sign != 0.0 else facing
	hide_telegraph()
	attack_started.emit(pattern)
	if stats != null and stats.is_miniboss and BossPatternCatalog.is_boss_pattern(pattern):
		_start_boss_attack(pattern)
		return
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
		if stats != null and stats.weapon_rect.has_area() and shape_node != null and shape_node.shape is RectangleShape2D:
			# La caja coincide con el arma del fotograma activo y nunca cubre la espalda.
			(shape_node.shape as RectangleShape2D).size = stats.weapon_rect.size
			var center: Vector2 = stats.weapon_rect.get_center()
			hitbox.position = Vector2(center.x * facing, center.y)
		elif shape_node != null and shape_node.shape is RectangleShape2D:
			var rect := shape_node.shape as RectangleShape2D
			rect.size = Vector2(maxf(24.0, reach), 18.0)
			hitbox.position = Vector2((rect.size.x * 0.5) * facing, -12.0)
		else:
			hitbox.position = Vector2(absf(hitbox.position.x) * facing, -12.0)
		if pattern == "slam" and (stats == null or not stats.weapon_rect.has_area()):
			# El golpe anunciado cubre el cuerpo de ALIA delante del atacante, no solo el suelo.
			hitbox.position = Vector2(maxf(20.0, reach * 0.42) * facing, -12.0)
		hitbox.set_active(true)
	_active_timer = stats.attack_active_sec if stats != null else 0.18
	cooldown = stats.attack_cooldown_sec if stats != null else 1.1


func _start_boss_attack(pattern: String) -> void:
	var damage := stats.damage if stats != null else 16
	cooldown = stats.attack_cooldown_sec if stats != null else 1.35
	if pattern == BossPatternCatalog.SHOCKWAVE:
		if hitbox != null:
			hitbox.set_active(false)
		_active_timer = 0.78
		call_deferred("_spawn_shockwaves", damage)
		return
	if hitbox != null:
		hitbox.damage = damage
		hitbox.knockback_x = 100.0 * facing
		hitbox.stun_sec = 0.0
		hitbox.attack_kind = StringName(pattern)
		var shape_node := hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var rect := shape_node.shape as RectangleShape2D
			if pattern == BossPatternCatalog.AREA:
				var radius := boss_profile.area_radius if boss_profile != null else 86.0
				rect.size = Vector2(radius * 2.0, 36.0)
				hitbox.position = Vector2(0, -12)
			else:
				var reach := boss_profile.melee_reach if boss_profile != null else 72.0
				rect.size = Vector2(reach, 22.0)
				hitbox.position = Vector2((reach * 0.5) * facing, -12.0)
		hitbox.set_active(true)
	_active_timer = 0.28 if pattern == BossPatternCatalog.AREA else (stats.attack_active_sec if stats != null else 0.2)


func _spawn_shockwaves(damage: int) -> void:
	if host == null or not is_instance_valid(host) or host.get_parent() == null:
		return
	var speed := 150.0
	if boss_profile != null:
		speed = boss_profile.shockwave_speed_for_phase(_boss_phase)
	for travel in [-1.0, 1.0]:
		var wave := BossShockwave.new()
		wave.name = "BossShockwave"
		host.get_parent().add_child(wave)
		wave.global_position = host.global_position
		wave.setup(travel, speed, damage)


func end_attack() -> void:
	if hitbox != null:
		hitbox.set_active(false)
	hide_telegraph()
	announced_pattern = ""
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
	announced_pattern = ""
	if telegraph_view != null:
		telegraph_view.hide_marks()


func wants_block() -> bool:
	if stats == null or stats.block_chance <= 0.0:
		return false
	return randf() < stats.block_chance


func _fire_bolt() -> void:
	_ensure_pool()
	if _projectile_pool == null or host == null:
		return
	var target := host.get_tree().get_first_node_in_group("alia_marker") as Node2D
	if target != null and absf(target.global_position.x - host.global_position.x) > 1.0:
		facing = signf(target.global_position.x - host.global_position.x)
	var origin := host.global_position + Vector2(12.0 * facing, -12.0)
	if target != null and target.global_position.distance_to(host.global_position) < 32.0:
		# A quemarropa nace en el cuerpo para no aparecer detrás de ALIA.
		origin = host.global_position + Vector2(0, -12.0)
	var dir := Vector2(facing, 0.0)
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
