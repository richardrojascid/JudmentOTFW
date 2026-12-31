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
## Límites horizontales de la arena. INF fuera de ella.
var arena_bounds: Vector2 = Vector2(-INF, INF)
var fire_reach: float = 100.0
var fire_breath: Variant = null
var tentacles: Array = []
var _hazards_prepared: bool = false


func _attack_sfx() -> String:
	if stats == null:
		return "soldier_attack"
	match stats.enemy_id:
		"ruin_guardian":
			return "guardian_attack"
		"winged_devourer":
			return "devourer_attack"
		"abyss_herald":
			return "herald_attack"
		"wandering_soul":
			return "soul_attack"
		_:
			return "soldier_attack"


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
		var enemy: EnemyBase = host as EnemyBase
		if enemy != null and enemy.brain != null:
			telegraph_view.progress = enemy.brain.progress()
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
	if telegraph != null and not telegraph.visible and host != null and stats != null:
		EventBus.enemy_telegraphed.emit(host.global_position, stats.is_miniboss)
	if telegraph != null:
		telegraph.visible = true
		telegraph.modulate.a = 0.8
		if telegraph_mark != null or telegraph_view != null:
			# La marca dibujada sustituye a la barra; el nodo conserva el estado.
			telegraph.self_modulate.a = 0.0
	if telegraph_view != null and announced_pattern != "":
		var reach := boss_profile.melee_reach if boss_profile != null else 72.0
		var radius := boss_profile.area_radius if boss_profile != null else 86.0
		if boss_profile != null:
			telegraph_view.configure(boss_profile, fire_reach)
		telegraph_view.show_pattern(announced_pattern, _boss_phase, facing, reach, radius)


func announce_pattern(pattern: String, phase: int, facing_sign: float) -> void:
	announced_pattern = pattern
	_boss_phase = phase
	facing = facing_sign if facing_sign != 0.0 else facing
	if boss_profile != null:
		_prepare_boss_pattern(pattern)


func _target() -> Node2D:
	return host.get_tree().get_first_node_in_group("alia_marker") as Node2D if host != null and host.is_inside_tree() else null


## Fija el objetivo del fuego y las posiciones de los tentáculos al empezar el aviso.
func _prepare_boss_pattern(pattern: String) -> void:
	_clear_hazards()
	_hazards_prepared = true
	var target: Node2D = _target()
	match pattern:
		BossPatternCatalog.FIRE:
			var dx: float = absf(target.global_position.x - host.global_position.x) if target != null else boss_profile.fire_preferred_distance
			fire_reach = clampf(dx, boss_profile.fire_min_reach, boss_profile.fire_max_reach)
			CombatFeedback.play_sfx("fire_charge", 0.0)
		BossPatternCatalog.TENTACLES:
			if target == null or host.get_parent() == null:
				return
			var bounds: Vector2 = arena_bounds
			if is_inf(bounds.x):
				bounds = Vector2(host.global_position.x - 200.0, host.global_position.x + 200.0)
			var spots: Array[Vector2] = BossTentacle.choose_positions(host.get_world_2d().direct_space_state, target.global_position, boss_profile.tentacles_for_phase(_boss_phase), boss_profile, bounds)
			for spot: Vector2 in spots:
				var tentacle: BossTentacle = BossTentacle.new()
				tentacle.setup(boss_profile, boss_profile.telegraph_for(pattern, _boss_phase))
				tentacle.audible = tentacles.is_empty()
				tentacle.position = (host.get_parent() as Node2D).to_local(spot) if host.get_parent() is Node2D else spot
				host.get_parent().add_child(tentacle)
				tentacles.append(tentacle)


func live_tentacles() -> Array[BossTentacle]:
	var out: Array[BossTentacle] = []
	for t: Variant in tentacles:
		if is_instance_valid(t) and (t as BossTentacle).phase != BossTentacle.Phase.DONE:
			out.append(t)
	return out


func _clear_hazards() -> void:
	_hazards_prepared = false
	for t: BossTentacle in live_tentacles():
		t.cancel()
	tentacles.clear()
	if fire_breath != null and is_instance_valid(fire_breath):
		fire_breath.stop()
	fire_breath = null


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
	if CombatFeedback != null and stats != null:
		CombatFeedback.play_sfx(_attack_sfx())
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
		hitbox.knockdown = pattern == "slam"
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
	if boss_profile == null:
		boss_profile = BossFightProfile.for_id(stats.enemy_id)
	if not _hazards_prepared or announced_pattern != pattern:
		_prepare_boss_pattern(pattern)
	_hazards_prepared = false
	if pattern == BossPatternCatalog.FIRE:
		hitbox.set_active(false)
		var breath: BossFireBreath = BossFireBreath.new()
		breath.direction = facing
		breath.mouth = CombatAssetCatalog.herald_mouth("offensive")
		breath.reach = fire_reach
		breath.spread = boss_profile.fire_spread
		breath.duration = boss_profile.fire_duration(_boss_phase)
		breath.tick_sec = boss_profile.fire_tick_sec
		breath.damage = boss_profile.fire_damage
		_active_timer = breath.duration
		breath.position = (host.get_parent() as Node2D).to_local(host.global_position) if host.get_parent() is Node2D else host.global_position
		host.get_parent().add_child(breath)
		fire_breath = breath
		return
	if pattern == BossPatternCatalog.TENTACLES:
		hitbox.set_active(false)
		_active_timer = boss_profile.tentacle_active_sec + boss_profile.tentacle_retract_sec
		for t: BossTentacle in live_tentacles():
			if t._age + 0.1 < t.warn_sec:
				# Nunca brota antes de cumplir su aviso.
				t.auto_erupt = true
				_active_timer = maxf(_active_timer, t.warn_sec - t._age + t.active_sec + t.retract_sec)
			else:
				t.erupt()
		return
	if telegraph_view != null:
		telegraph_view.configure(boss_profile, fire_reach)
		telegraph_view.show_strike(pattern, facing, boss_profile.melee_reach, boss_profile.area_radius)
	CombatFeedback.play_sfx("swing" if pattern == BossPatternCatalog.MELEE else "boss_slam")
	if pattern != BossPatternCatalog.MELEE:
		CombatFeedback.request_camera_shake(2.5, 0.2)
	if pattern == BossPatternCatalog.SHOCKWAVE:
		if hitbox != null:
			hitbox.set_active(false)
		_active_timer = boss_profile.shockwave_range / boss_profile.shockwave_speed_for_phase(_boss_phase)
		call_deferred("_spawn_shockwaves", damage)
		return
	if hitbox != null:
		hitbox.damage = damage
		hitbox.knockback_x = 100.0 * facing
		hitbox.stun_sec = 0.0
		hitbox.attack_kind = StringName(pattern)
		hitbox.knockdown = true
		var shape_node := hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var rect := shape_node.shape as RectangleShape2D
			if pattern == BossPatternCatalog.AREA:
				var radius := boss_profile.area_radius if boss_profile != null else 86.0
				rect.size = Vector2(radius * 2.0, boss_profile.area_height)
				hitbox.position = Vector2(0, -boss_profile.area_height * 0.5)
				var target: Node2D = _target()
				if target != null and target.global_position.x != host.global_position.x:
					hitbox.knockback_x = 100.0 * signf(target.global_position.x - host.global_position.x)
			else:
				var reach := boss_profile.melee_reach if boss_profile != null else 72.0
				rect.size = Vector2(reach, boss_profile.melee_height)
				hitbox.position = Vector2((reach * 0.5) * facing, -boss_profile.melee_height * 0.5)
		hitbox.set_active(true)
	_active_timer = 0.28 if pattern == BossPatternCatalog.AREA else (stats.attack_active_sec if stats != null else 0.2)


func _spawn_shockwaves(damage: int) -> void:
	if host == null or not is_instance_valid(host) or host.get_parent() == null:
		return
	var speed := 150.0
	if boss_profile != null:
		speed = boss_profile.shockwave_speed_for_phase(_boss_phase)
	var shared: Dictionary = {}
	var travel_range: float = boss_profile.shockwave_range if boss_profile != null else 130.0
	for travel in [-1.0, 1.0]:
		var wave := BossShockwave.new()
		wave.name = "BossShockwave"
		wave.setup(travel, speed, damage, travel_range)
		wave.shared = shared
		host.get_parent().add_child(wave, true)
		wave.global_position = host.global_position


func end_attack() -> void:
	if hitbox != null:
		hitbox.set_active(false)
	if fire_breath != null and is_instance_valid(fire_breath):
		fire_breath.stop()
	fire_breath = null
	_hazards_prepared = false
	hide_telegraph()
	announced_pattern = ""
	combo_index += 1
	if stats != null and combo_index >= stats.combo_hits:
		combo_index = 0
	attack_finished.emit(_pattern)


func interrupt() -> void:
	_active_timer = 0.0
	if _hazards_prepared or fire_breath != null or not tentacles.is_empty():
		_clear_hazards()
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
