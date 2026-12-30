class_name EnemyMovement
extends Node

## Movimiento terrestre o aéreo. No atraviesa paredes; se detiene en bordes.

const GRAVITY: float = 640.0
## Amortiguación del empuje. La distancia recorrida es aproximadamente fuerza / KNOCKBACK_DECAY.
const KNOCKBACK_DECAY: float = 5.0

var host: CharacterBody2D
var stats: EnemyStats
var facing_controller: EnemyFacing
## Dirección lógica. Cuando hay EnemyFacing, este es la única fuente de verdad.
var facing: float:
	get:
		return facing_controller.direction if facing_controller != null else _facing
	set(value):
		if facing_controller != null:
			facing_controller.set_direction(value)
		elif value != 0.0:
			_facing = signf(value)
var _facing: float = 1.0
var patrol_origin: float = 0.0
var patrol_min_x: float = -INF
var knockback: Vector2 = Vector2.ZERO
var _knockback_fresh: bool = false


func setup(owner_body: CharacterBody2D, owner_stats: EnemyStats) -> void:
	host = owner_body
	stats = owner_stats
	patrol_origin = owner_body.global_position.x


func apply_gravity(delta: float) -> void:
	if stats != null and stats.flying:
		return
	host.velocity.y += GRAVITY * delta
	if host.is_on_floor():
		host.velocity.y = 0.0


func patrol(speed: float, sensors: EnemySensors) -> void:
	var distance := stats.patrol_distance if stats != null else 72.0
	var left := maxf(patrol_origin - distance, patrol_min_x)
	var right := patrol_origin + distance
	if host.global_position.x <= left:
		facing = 1.0
	elif host.global_position.x >= right:
		facing = -1.0
	if sensors != null and (sensors.at_ledge or sensors.at_wall):
		facing *= -1.0
	host.velocity.x = facing * speed


func chase(target: Node2D, speed: float, sensors: EnemySensors) -> void:
	if target == null:
		host.velocity.x = 0.0
		return
	var dx: float = target.global_position.x - host.global_position.x
	var dir := signf(dx)
	var inside_deadzone: bool = false
	if facing_controller != null:
		facing_controller.face_delta(dx)
		inside_deadzone = absf(dx) <= facing_controller.tolerance
	elif dir != 0.0:
		facing = dir
	if sensors != null and (sensors.at_ledge or sensors.at_wall) and (stats == null or not stats.flying):
		host.velocity.x = 0.0
		return
	host.velocity.x = 0.0 if inside_deadzone else facing * speed
	if stats != null and stats.flying:
		var desired_y := target.global_position.y - 48.0
		host.velocity.y = clampf(desired_y - host.global_position.y, -speed, speed)


func retreat(from: Node2D, speed: float) -> void:
	if from == null:
		host.velocity.x = -facing * speed
		return
	var dir := signf(host.global_position.x - from.global_position.x)
	if facing_controller != null:
		# Retrocede sin dar la espalda al objetivo.
		facing_controller.face_delta(from.global_position.x - host.global_position.x)
		if dir == 0.0:
			dir = -facing
	elif dir != 0.0:
		facing = dir
	host.velocity.x = dir * speed
	if stats != null and stats.flying:
		host.velocity.y = -speed * 0.35


func return_home(home: Vector2, speed: float, keep_facing: bool = false) -> void:
	var dir := signf(home.x - host.global_position.x)
	if absf(home.x - host.global_position.x) < 3.0:
		host.velocity.x = 0.0
	else:
		if not keep_facing:
			facing = dir if dir != 0.0 else facing
		host.velocity.x = dir * speed
	if stats != null and stats.flying:
		host.velocity.y = clampf(home.y - host.global_position.y, -speed, speed)


func stop_horizontal() -> void:
	host.velocity.x = 0.0
	if stats != null and stats.flying:
		host.velocity.y *= 0.85


func hover(delta: float) -> void:
	if stats == null or not stats.flying:
		return
	host.global_position.y += sin(Time.get_ticks_msec() * 0.003 + patrol_origin) * 8.0 * delta


func start_knockback(impulse: Vector2) -> void:
	knockback = impulse
	_knockback_fresh = true


## El empuje fija la velocidad mientras dura. Sumarlo en cada cuadro la acumulaba.
func apply_knockback(delta: float) -> void:
	if knockback == Vector2.ZERO:
		return
	var decay: float = exp(-KNOCKBACK_DECAY * delta)
	if stats != null and stats.flying:
		# Sin gravedad, el impulso vertical también se amortigua.
		if knockback.y != 0.0:
			if absf(knockback.y) < 4.0:
				knockback.y = 0.0
			host.velocity.y = knockback.y
			knockback.y *= decay
	elif _knockback_fresh:
		if knockback.y != 0.0:
			host.velocity.y = knockback.y
		knockback.y = 0.0
	_knockback_fresh = false
	if absf(knockback.x) < 4.0:
		if knockback.x != 0.0:
			host.velocity.x = 0.0
		knockback.x = 0.0
		return
	host.velocity.x = knockback.x
	knockback.x *= decay
