class_name EnemyBrain
extends Node

## IA con estados Idle, Patrol, Alert, Chase, Telegraph, Attack, Recovery, Stagger, Retreat, Death.

enum BrainState { IDLE, PATROL, ALERT, CHASE, TELEGRAPH, ATTACK, RECOVERY, STAGGER, RETREAT, DEATH, RETURN, INTRO }

var host: EnemyBase
var stats: EnemyStats
var state: BrainState = BrainState.PATROL
var timer: float = 0.0
var pattern_index: int = 0
var phase: int = 1
var intro_done: bool = false
var announced_pattern: String = ""
var boss_profile: BossFightProfile
var _block_gap: float = 0.0
var _intro_left: float = -1.0
## Posición de ALIA cuando un enemigo terrestre abandonó la persecución.
var _gave_up_at: Vector2 = Vector2.INF
var _dive_direction: Vector2 = Vector2.ZERO
## Distancia a la que un enemigo que vuelve a su zona sigue vigilando a ALIA.
const WATCH_DISTANCE: float = 96.0
## Distancia que ALIA debe moverse para que se reanude una persecución abandonada.
const REENGAGE_SHIFT: float = 24.0
## Recorrido máximo de una picada más allá del punto apuntado.
const DIVE_OVERSHOOT: float = 14.0
var _dive_left: float = 0.0
var _backing_off: bool = false
var state_duration: float = 0.0
## Tiempo que el jefe lleva buscando la distancia de su próximo patrón.
var _boss_seek: float = 0.0
var _boss_deferred: bool = false
const BOSS_SEEK_LIMIT: float = 1.6


func setup(owner_enemy: EnemyBase, owner_stats: EnemyStats) -> void:
	host = owner_enemy
	stats = owner_stats
	if stats != null and stats.is_dummy:
		state = BrainState.IDLE
	elif stats != null and stats.is_miniboss:
		boss_profile = BossFightProfile.for_id(stats.enemy_id)
		state = BrainState.INTRO
		timer = boss_profile.entrance_sec
	else:
		state = BrainState.PATROL


func state_name() -> String:
	return BrainState.keys()[state]


func tick(delta: float) -> void:
	if host == null or stats == null:
		return
	if stats.is_dummy:
		state = BrainState.IDLE
		host.movement.apply_gravity(delta)
		host.movement.stop_horizontal()
		return
	if state == BrainState.DEATH:
		host.movement.stop_horizontal()
		return
	if host.stun_timer > 0.0:
		state = BrainState.STAGGER
	timer = maxf(timer - delta, 0.0)
	_block_gap = maxf(_block_gap - delta, 0.0)
	host.movement.apply_gravity(delta)
	if _gave_up_at != Vector2.INF and host.sensors.target != null:
		if host.sensors.target.global_position.distance_to(_gave_up_at) > REENGAGE_SHIFT:
			_gave_up_at = Vector2.INF
	_update_facing()
	match state:
		BrainState.INTRO:
			host.movement.stop_horizontal()
			if timer <= 0.0:
				intro_done = true
				_change_state(BrainState.IDLE)
		BrainState.IDLE:
			host.movement.stop_horizontal()
			host.movement.hover(delta)
			if host.sensors.in_detect_range() and not host.sensors.outside_zone:
				_change_state(BrainState.ALERT, 0.28)
			elif timer <= 0.0:
				_change_state(BrainState.PATROL)
		BrainState.PATROL:
			if _watching_outside_zone():
				host.movement.stop_horizontal()
			else:
				host.movement.patrol(stats.move_speed, host.sensors)
			host.movement.hover(delta)
			if _can_engage():
				_change_state(BrainState.ALERT, 0.22)
		BrainState.ALERT:
			host.movement.stop_horizontal()
			if not host.sensors.in_detect_range():
				_change_state(BrainState.PATROL)
			elif timer <= 0.0:
				_change_state(BrainState.CHASE)
		BrainState.CHASE:
			_tick_chase(delta)
		BrainState.TELEGRAPH:
			host.movement.stop_horizontal()
			_yield_space(delta)
			host.combat.begin_telegraph()
			if timer <= 0.0:
				_begin_attack()
		BrainState.ATTACK:
			if host.combat._pattern == "dive" and host.sensors.target != null:
				host.velocity = _dive_velocity(delta)
			else:
				host.movement.stop_horizontal()
			if timer <= 0.0 and host.combat._active_timer <= 0.0:
				_after_attack()
		BrainState.RECOVERY:
			host.movement.stop_horizontal()
			host.combat.vulnerable = true
			if host.combat.telegraph_view != null:
				host.combat.telegraph_view.show_vulnerability()
			if timer <= 0.0:
				host.combat.vulnerable = false
				if host.combat.telegraph_view != null:
					host.combat.telegraph_view.hide_marks()
				_change_state(BrainState.CHASE if host.sensors.in_detect_range() else BrainState.RETURN)
		BrainState.STAGGER:
			host.velocity.x = move_toward(host.velocity.x, 0.0, 400.0 * delta)
			host.combat.interrupt()
			if host.stun_timer <= 0.0:
				if _intro_left >= 0.0:
					# Un golpe durante la presentación no la da por terminada.
					_change_state(BrainState.INTRO, _intro_left)
					_intro_left = -1.0
				else:
					_change_state(BrainState.RECOVERY, 0.2)
		BrainState.RETREAT:
			host.movement.retreat(host.sensors.target, stats.chase_speed)
			if timer <= 0.0:
				_change_state(BrainState.RECOVERY, stats.recovery_sec)
		BrainState.RETURN:
			host.movement.return_home(host.home_position, stats.move_speed, _watching_target())
			# En tierra el punto de origen puede estar por encima del suelo.
			var to_home: float = host.global_position.distance_to(host.home_position) if stats.flying else absf(host.global_position.x - host.home_position.x)
			if to_home < 6.0:
				_change_state(BrainState.PATROL)
			elif _can_engage():
				_change_state(BrainState.CHASE)
		_:
			pass
	if host.sensors.outside_zone and state in [BrainState.CHASE, BrainState.ALERT, BrainState.TELEGRAPH]:
		host.combat.interrupt()
		if absf(host.global_position.x - host.home_position.x) > stats.chase_limit:
			_give_up()
		_change_state(BrainState.RETURN)


func _can_engage() -> bool:
	return _gave_up_at == Vector2.INF and host.sensors.in_detect_range() and not host.sensors.outside_zone


## Evita alternar entre perseguir y regresar si ALIA sigue en el mismo sitio.
func _give_up() -> void:
	if not stats.flying and not stats.is_miniboss and host.sensors.target != null:
		_gave_up_at = host.sensors.target.global_position


## Mantiene la mirada en ALIA fuera de los ataques comprometidos.
func _update_facing() -> void:
	var facing_ctl: EnemyFacing = host.facing_controller
	if facing_ctl == null:
		return
	if state != BrainState.TELEGRAPH and state != BrainState.ATTACK:
		facing_ctl.unlock()
	var target: Node2D = host.sensors.target
	if target == null or not is_instance_valid(target):
		return
	var dx: float = target.global_position.x - host.global_position.x
	match state:
		BrainState.INTRO, BrainState.ALERT, BrainState.CHASE, BrainState.RETREAT, BrainState.RECOVERY:
			facing_ctl.face_delta(dx)
		BrainState.TELEGRAPH, BrainState.ATTACK:
			# Solo llega a girar si el patrón no bloquea la dirección.
			facing_ctl.face_delta(dx)
		BrainState.IDLE:
			if host.sensors.in_detect_range() or _watching_target():
				facing_ctl.face_delta(dx)
		BrainState.RETURN:
			if _watching_target():
				facing_ctl.face_delta(dx)
		BrainState.PATROL:
			if _watching_outside_zone():
				facing_ctl.face_delta(dx)


func _watching_target() -> bool:
	return host.sensors.target != null and host.sensors.can_see_target and host.sensors.distance_to_target <= WATCH_DISTANCE


func _watching_outside_zone() -> bool:
	return host.sensors.outside_zone and _watching_target()


func _locks_facing(pattern: String) -> bool:
	return not stats.facing_free_patterns.has(pattern)


func _commit_facing(pattern: String) -> void:
	var facing_ctl: EnemyFacing = host.facing_controller
	if facing_ctl == null:
		return
	facing_ctl.unlock()
	if host.sensors.target != null:
		facing_ctl.commit_towards(host.sensors.target.global_position.x - host.global_position.x)
	if _locks_facing(pattern):
		facing_ctl.lock()


func _release_facing() -> void:
	var facing_ctl: EnemyFacing = host.facing_controller
	if facing_ctl == null:
		return
	facing_ctl.unlock()
	if host.sensors.target != null and is_instance_valid(host.sensors.target):
		facing_ctl.face_target(host.global_position.x, host.sensors.target.global_position.x)


## La picada sigue la trayectoria fijada al salir y termina poco después del punto apuntado.
func _dive_velocity(delta: float = 0.0) -> Vector2:
	if _dive_left <= 0.0:
		if host.combat._active_timer > 0.0:
			host.combat._active_timer = 0.0
			host.combat.end_attack()
		timer = 0.0
		return Vector2.ZERO
	_dive_left -= stats.dive_speed * delta
	return _dive_direction * stats.dive_speed


## Si ALIA se mete dentro del enemigo durante el aviso, este cede un paso hacia atrás.
func _yield_space(_delta: float) -> void:
	var target: Node2D = host.sensors.target
	if target == null or stats.min_spacing <= 0.0 or stats.flying or stats.is_miniboss or stats.chase_speed <= 0.0:
		return
	var ahead: float = (target.global_position.x - host.global_position.x) * host.movement.facing
	if ahead > -4.0 and ahead < stats.min_spacing * 0.6 and _can_back_off():
		host.velocity.x = -host.movement.facing * stats.chase_speed * 0.8


func _can_back_off() -> bool:
	var back: float = -host.movement.facing
	var probe: Vector2 = host.global_position + Vector2(back * 14.0, -10.0)
	if absf(probe.x - host.home_position.x) > stats.chase_limit or probe.x < host.movement.patrol_min_x:
		return false
	var bounds: Vector2 = host.combat.arena_bounds
	if probe.x < bounds.x + 10.0 or probe.x > bounds.y - 10.0:
		return false
	if host.test_move(host.global_transform, Vector2(back * 6.0, 0.0)):
		return false
	return host.sensors.ground_below(probe) != Vector2.INF


## Espera a distancia de arma en lugar de caminar hasta dentro de ALIA.
func _hold_spacing() -> void:
	var target: Node2D = host.sensors.target
	if target == null or stats.ranged or stats.min_spacing <= 0.0:
		return
	var dx: float = absf(target.global_position.x - host.global_position.x)
	if stats.flying:
		if dx < stats.min_spacing:
			host.movement.retreat(target, stats.chase_speed * 0.6)
			host.velocity.y = clampf(target.global_position.y - 30.0 - host.global_position.y, -stats.chase_speed, stats.chase_speed)
		elif dx < stats.attack_range and not host.combat.can_attack():
			host.velocity.x = 0.0
		return
	if dx <= host.sensors.engage_distance() - 2.0:
		host.movement.stop_horizontal()
	if dx < stats.min_spacing:
		_backing_off = true
	elif dx >= stats.min_spacing + 6.0:
		_backing_off = false
	if _backing_off and not host.combat.can_attack() and _can_back_off():
		host.velocity.x = -host.movement.facing * stats.move_speed


func on_stagger() -> void:
	if state == BrainState.DEATH:
		return
	if host.facing_controller != null:
		host.facing_controller.unlock()
	if state == BrainState.INTRO:
		_intro_left = timer
	_change_state(BrainState.STAGGER)


func on_death() -> void:
	state = BrainState.DEATH
	host.combat.interrupt()


func reset_brain() -> void:
	intro_done = false
	_intro_left = -1.0
	_gave_up_at = Vector2.INF
	pattern_index = 0
	phase = 1
	_block_gap = 0.0
	host.stun_timer = 0.0
	announced_pattern = ""
	_dive_direction = Vector2.ZERO
	_dive_left = 0.0
	_backing_off = false
	_boss_seek = 0.0
	if host.facing_controller != null:
		host.facing_controller.reset()
	if stats != null and stats.is_miniboss:
		boss_profile = BossFightProfile.for_id(stats.enemy_id)
		state = BrainState.INTRO
		timer = boss_profile.entrance_sec
	elif stats != null and stats.is_dummy:
		state = BrainState.IDLE
	else:
		state = BrainState.PATROL
		timer = 0.0


func _tick_chase(_delta: float) -> void:
	if stats.flying and stats.ranged:
		_position_soul()
	elif stats.flying:
		host.movement.chase(host.sensors.target, stats.chase_speed, host.sensors)
		if host.sensors.target != null:
			var hover_y := host.sensors.target.global_position.y - 24.0
			host.velocity.y = clampf(hover_y - host.global_position.y, -stats.chase_speed, stats.chase_speed)
	else:
		var before: float = host.velocity.x
		host.movement.chase(host.sensors.target, stats.chase_speed, host.sensors)
		if stats.is_miniboss:
			_hold_spacing()
			# Arranque y frenada graduales: el jefe comunica su peso.
			host.velocity.x = move_toward(before, host.velocity.x, 260.0 * _delta)
	if not stats.is_miniboss:
		_hold_spacing()
	if host.sensors.distance_to_target > stats.detect_radius * 1.35 or not host.sensors.can_see_target:
		if not host.sensors.can_see_target:
			_give_up()
		_change_state(BrainState.RETURN)
		return
	if stats.block_chance > 0.0 and _block_gap <= 0.0 and host.block_timer <= 0.0 and host.combat.wants_block() and host.sensors.in_attack_range():
		host.combat.blocking = true
		host.block_timer = 0.45
		_block_gap = 1.4
	if host.block_timer > 0.0:
		host.combat.blocking = true
		host.movement.stop_horizontal()
		return
	host.combat.blocking = false
	if stats.is_miniboss:
		_tick_boss_choice(_delta)
		return
	if host.sensors.in_attack_range() and host.combat.can_attack():
		_backing_off = false
		var telegraph := stats.telegraph_sec
		announced_pattern = _next_pattern()
		if stats.is_miniboss:
			if boss_profile == null:
				boss_profile = BossFightProfile.for_id(stats.enemy_id)
			telegraph = boss_profile.telegraph_for_phase(phase)
			host.combat.boss_profile = boss_profile
		_commit_facing(announced_pattern)
		host.combat.announce_pattern(announced_pattern, phase, host.movement.facing)
		host.combat.begin_telegraph()
		_change_state(BrainState.TELEGRAPH, telegraph)


## Cada patrón del jefe tiene su propia distancia de inicio.
func _tick_boss_choice(delta: float) -> void:
	var target: Node2D = host.sensors.target
	if target == null or not host.combat.can_attack():
		return
	if boss_profile == null:
		boss_profile = BossFightProfile.for_id(stats.enemy_id)
	var sequence: PackedStringArray = boss_profile.patterns_for_phase(phase)
	if sequence.is_empty():
		sequence = stats.patterns
	var pattern: String = sequence[pattern_index % sequence.size()]
	var dx: float = absf(target.global_position.x - host.global_position.x)
	var dy: float = absf(target.global_position.y - host.global_position.y)
	_boss_seek += delta
	var ready_now: bool = dx <= boss_profile.engage_for(pattern, host.sensors.engage_distance())
	if pattern != BossPatternCatalog.TENTACLES and dy > 48.0:
		ready_now = false
	if pattern == BossPatternCatalog.FIRE and ready_now and dx < boss_profile.fire_preferred_distance - 8.0:
		if _boss_seek < BOSS_SEEK_LIMIT and _can_back_off():
			# Se repliega para tomar distancia antes de exhalar.
			host.velocity.x = -host.movement.facing * stats.chase_speed * 1.3
			return
		ready_now = dx >= boss_profile.fire_min_reach - 10.0
	if not ready_now:
		var fire_blocked: bool = pattern == BossPatternCatalog.FIRE and dy <= 48.0 and dx < boss_profile.fire_min_reach
		if not fire_blocked and _boss_seek < BOSS_SEEK_LIMIT and not (dy > 48.0 and _boss_seek > 0.6):
			return
		var fallback: String = ""
		if dy > 48.0 and sequence.has(BossPatternCatalog.TENTACLES):
			fallback = BossPatternCatalog.TENTACLES
		elif dy <= 48.0:
			for i in sequence.size():
				var option: String = sequence[(pattern_index + 1 + i) % sequence.size()]
				if option != BossPatternCatalog.FIRE and dx <= boss_profile.engage_for(option, host.sensors.engage_distance()):
					fallback = option
					break
		if fallback == "":
			return
		pattern = fallback
	_boss_seek = 0.0
	# Un patrón que no pudo usarse se reintenta en el siguiente turno.
	if pattern == sequence[pattern_index % sequence.size()] or _boss_deferred:
		pattern_index += 1
		_boss_deferred = false
	else:
		_boss_deferred = true
	_backing_off = false
	announced_pattern = pattern
	host.combat.boss_profile = boss_profile
	_commit_facing(pattern)
	host.combat.announce_pattern(pattern, phase, host.movement.facing)
	host.combat.begin_telegraph()
	_change_state(BrainState.TELEGRAPH, boss_profile.telegraph_for(pattern, phase))


func _position_soul() -> void:
	var target := host.sensors.target
	if target == null:
		host.movement.stop_horizontal()
		return
	var dist := host.sensors.distance_to_target
	var dx := absf(target.global_position.x - host.global_position.x)
	var desired_y := target.global_position.y - 52.0
	host.velocity.y = clampf(desired_y - host.global_position.y, -stats.chase_speed, stats.chase_speed)
	if dx < 70.0:
		host.movement.retreat(target, stats.chase_speed)
	elif dx > 112.0:
		host.movement.chase(target, stats.move_speed, host.sensors)
	else:
		host.movement.stop_horizontal()


func _begin_attack() -> void:
	var pattern := announced_pattern if announced_pattern != "" else _next_pattern()
	announced_pattern = ""
	if host.facing_controller != null and not host.facing_controller.locked and _locks_facing(pattern):
		_commit_facing(pattern)
	host.combat.start_attack(pattern, host.movement.facing)
	_change_state(BrainState.ATTACK, stats.attack_active_sec + 0.04)
	if pattern == "charge":
		host.velocity.x = host.movement.facing * stats.chase_speed * 1.6
	if pattern == "dive" and host.sensors.target != null:
		var aim: Vector2 = host.sensors.target.global_position + Vector2(0, -14.0) - host.global_position
		_dive_left = aim.length() + DIVE_OVERSHOOT
		_dive_direction = aim.normalized() if aim.length() > 1.0 else Vector2(host.movement.facing, 0.0)
		_dive_direction.x = absf(_dive_direction.x) * host.movement.facing
		host.velocity = _dive_velocity()


func _after_attack() -> void:
	_release_facing()
	if stats.flying and not stats.ranged:
		_change_state(BrainState.RETREAT, 0.38)
		return
	var recovery := stats.recovery_sec
	if stats.is_miniboss:
		if boss_profile == null:
			boss_profile = BossFightProfile.for_id(stats.enemy_id)
		recovery = boss_profile.recovery_for(host.combat._pattern)
	_change_state(BrainState.RECOVERY, recovery)


func _next_pattern() -> String:
	if stats.patterns.is_empty():
		return "melee"
	if stats.is_miniboss:
		if boss_profile == null:
			boss_profile = BossFightProfile.for_id(stats.enemy_id)
		var sequence := boss_profile.patterns_for_phase(phase)
		if sequence.is_empty():
			sequence = stats.patterns
		var pattern := sequence[pattern_index % sequence.size()]
		pattern_index += 1
		return pattern
	return stats.patterns[0]


func _change_state(next: BrainState, duration: float = 0.0) -> void:
	state = next
	timer = duration
	state_duration = duration


## Avance de 0 a 1 del estado temporizado actual.
func progress() -> float:
	return clampf(1.0 - timer / state_duration, 0.0, 1.0) if state_duration > 0.0 else 0.0


func notify_phase_from_health() -> void:
	if stats == null or not stats.is_miniboss:
		return
	if phase < 2 and host.enemy_health.ratio() <= stats.phase2_health_ratio:
		phase = 2
		EventBus.herald_phase_changed.emit(2)
		stats.chase_speed *= 1.18
		stats.telegraph_sec *= 0.85
