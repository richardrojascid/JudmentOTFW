class_name HeraldMobility
extends Node

## Movilidad del Heraldo: giro con pausa intermedia, salto con arco y desvanecimiento avisado.
## No sustituye fuego, tentáculos ni el sprite aprobado.

enum Phase { IDLE, TURN, ANTICIPATE, AIR, LAND, VANISH, WARN, REAPPEAR }

const TURN_SEC: float = 0.16
const ANTICIPATE_SEC: float = 0.32
const LAND_SEC: float = 0.28
const VANISH_SEC: float = 0.4
const WARN_SEC: float = 1.0
const COOLDOWN: float = 3.4

var host: EnemyBase
var phase: Phase = Phase.IDLE
var jumps: int = 0
var vanishes: int = 0
var turns: int = 0

var _timer: float = 0.0
var _cooldown: float = 1.2
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _air_t: float = 0.0
var _air_dur: float = 0.55
var _last_facing: float = 1.0
var _marker: Node2D
var _saved_y: float = 0.0


func setup(owner_enemy: EnemyBase) -> void:
	host = owner_enemy
	_last_facing = host.get_facing_sign() if host != null else 1.0


func busy() -> bool:
	return phase != Phase.IDLE


func tick(delta: float) -> void:
	if host == null or host.stats == null or not host.stats.is_miniboss:
		return
	if host.is_dead():
		_clear_mark()
		if host.sprite != null:
			host.sprite.modulate.a = 1.0
		phase = Phase.IDLE
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	var facing: float = host.get_facing_sign()
	if phase == Phase.IDLE and facing != _last_facing:
		_begin_turn()
	_last_facing = facing
	if phase == Phase.IDLE:
		_maybe_start()
		return
	_timer -= delta
	match phase:
		Phase.TURN:
			host.velocity.x = 0.0
			if _timer <= 0.0:
				phase = Phase.IDLE
		Phase.ANTICIPATE:
			host.velocity = Vector2.ZERO
			if host.sprite != null:
				host.sprite.position.y = host.animation._base_position.y + 4.0
			if _timer <= 0.0:
				_begin_air()
		Phase.AIR:
			_air_t += delta
			var u: float = clampf(_air_t / _air_dur, 0.0, 1.0)
			var pos: Vector2 = _from.lerp(_to, u)
			pos.y -= sin(u * PI) * 46.0
			host.global_position = pos
			host.velocity = Vector2.ZERO
			if u >= 1.0:
				_begin_land()
		Phase.LAND:
			host.velocity = Vector2.ZERO
			if _timer <= 0.0:
				if host.sprite != null and host.animation != null:
					host.sprite.position = host.animation._base_position
				phase = Phase.IDLE
				_cooldown = COOLDOWN
		Phase.VANISH:
			if host.sprite != null:
				host.sprite.modulate.a = clampf(_timer / VANISH_SEC, 0.0, 1.0)
			if host.hurtbox != null:
				host.hurtbox.set_invulnerable(true)
			if _timer <= 0.0:
				_begin_warn()
		Phase.WARN:
			if _timer <= 0.0:
				_finish_reappear()
		Phase.REAPPEAR:
			if host.sprite != null:
				host.sprite.modulate.a = 1.0
			if _timer <= 0.0:
				if host.hurtbox != null:
					host.hurtbox.set_invulnerable(false)
				phase = Phase.IDLE
				_cooldown = COOLDOWN


func _maybe_start() -> void:
	if _cooldown > 0.0 or host.brain == null:
		return
	var state_name: String = host.get_ai_state_name()
	if state_name != "CHASE" and state_name != "IDLE":
		return
	if host.combat != null and (host.combat.announced_pattern != "" or host.combat.cooldown > 0.45):
		return
	if host.stun_timer > 0.0:
		return
	var player: Node2D = host.get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player != null and player.global_position.distance_to(host.global_position) < 84.0:
		return
	var phase_n: int = host.brain.phase
	if phase_n >= 2 and vanishes < jumps:
		_begin_vanish()
	elif jumps < 2 or phase_n >= 2:
		_begin_jump()


func _begin_turn() -> void:
	phase = Phase.TURN
	_timer = TURN_SEC
	turns += 1


func _begin_jump() -> void:
	var dest: Vector2 = _pick_landing()
	if dest == Vector2.INF:
		_cooldown = 1.0
		return
	phase = Phase.ANTICIPATE
	_timer = ANTICIPATE_SEC
	_from = host.global_position
	_to = dest
	jumps += 1
	CombatFeedback.play_sfx("boss_slam", 0.0)


func _begin_air() -> void:
	phase = Phase.AIR
	_air_t = 0.0
	_from = host.global_position


func _begin_land() -> void:
	phase = Phase.LAND
	_timer = LAND_SEC
	host.global_position = Vector2(_to.x, _ground_y(_to.x))
	var wave := BossShockwave.new()
	wave.setup(1.0, 150.0, 8, 90.0)
	wave.position = host.global_position
	var other := BossShockwave.new()
	other.setup(-1.0, 150.0, 8, 90.0)
	other.position = host.global_position
	other.shared = wave.shared
	wave.shared = other.shared
	if host.get_parent() != null:
		host.get_parent().add_child(wave)
		host.get_parent().add_child(other)
	CombatFeedback.request_camera_shake(1.6, 0.18)


func _begin_vanish() -> void:
	phase = Phase.VANISH
	_timer = VANISH_SEC
	vanishes += 1
	_saved_y = host.global_position.y


func _begin_warn() -> void:
	phase = Phase.WARN
	_timer = WARN_SEC
	if host.sprite != null:
		host.sprite.modulate.a = 0.0
	var dest: Vector2 = _pick_landing()
	if dest == Vector2.INF:
		dest = host.global_position
	_to = dest
	_marker = Node2D.new()
	_marker.name = "ReappearMark"
	_marker.z_index = 5
	if host.get_parent() != null:
		host.get_parent().add_child(_marker)
	_marker.global_position = dest
	_marker.set_script(load("res://scripts/enemies/boss/herald_reappear_mark.gd"))


func _finish_reappear() -> void:
	host.global_position = Vector2(_to.x, _ground_y(_to.x))
	if host.sprite != null:
		host.sprite.modulate.a = 1.0
	_clear_mark()
	phase = Phase.REAPPEAR
	_timer = 0.22


func _clear_mark() -> void:
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = null


func _ground_y(x: float) -> float:
	if host.sensors == null:
		return host.global_position.y
	var hit: Vector2 = host.sensors.ground_below(Vector2(x, host.global_position.y - 48.0), 120.0)
	if hit == Vector2.INF:
		return host.global_position.y
	return hit.y


func _pick_landing() -> Vector2:
	var player: Node2D = host.get_tree().get_first_node_in_group("alia_marker") as Node2D
	var stand_y: float = _ground_y(host.global_position.x)
	var candidates: Array[Vector2] = [
		Vector2(1808, stand_y),
		Vector2(1888, stand_y),
		Vector2(1968, stand_y),
		Vector2(1840, stand_y),
	]
	var best: Vector2 = Vector2.INF
	var best_score: float = -INF
	for spot: Vector2 in candidates:
		if player != null and spot.distance_to(player.global_position) < 56.0:
			continue
		if spot.x < 1772.0 or spot.x > 2000.0:
			continue
		var score: float = -absf(spot.x - host.global_position.x)
		if player != null:
			score += absf(spot.x - player.global_position.x) * 0.15
		if score > best_score:
			best_score = score
			best = spot
	return best
