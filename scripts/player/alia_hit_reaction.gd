class_name AliaHitReaction
extends RefCounted

## Reacción de ALIA a un golpe. El empuje fija la velocidad y decae; nunca se acumula.
## Ligero: "light". Pesado: "impact" -> "air" -> "fall" -> "down" -> "getup" -> "".

signal phase_changed(phase: String)

var light_push: float = 130.0
var light_lift: float = -70.0
var light_decay: float = 9.0
var block_push: float = 90.0
var block_sec: float = 0.12
var heavy_push: float = 120.0
var heavy_lift: float = -190.0
var impact_sec: float = 0.08
var air_drag: float = 1.6
var max_air_sec: float = 1.0
var down_sec: float = 0.4
var getup_sec: float = 0.35
var ground_friction: float = 600.0
var grace_sec: float = 0.5
## Tiempo mínimo tras levantarse antes de poder ser derribada otra vez.
var knockdown_cooldown: float = 1.5

var phase: String = ""
var elapsed: float = 0.0
var duration: float = 0.0
var direction: float = -1.0
var push: float = 0.0
var cooldown: float = 0.0
var _air_time: float = 0.0


func is_active() -> bool:
	return phase != ""


func is_knockdown() -> bool:
	return phase in ["impact", "air", "fall", "down", "getup"]


func progress() -> float:
	return clampf(elapsed / duration, 0.0, 1.0) if duration > 0.0 else 0.0


func _enter(next: String, length: float = 0.0) -> void:
	phase = next
	elapsed = 0.0
	duration = length
	phase_changed.emit(next)


func start_light(body: CharacterBody2D, dir: float, length: float) -> void:
	direction = dir
	push = light_push * dir
	body.velocity = Vector2(push, light_lift if body.is_on_floor() else minf(body.velocity.y, light_lift))
	_enter("light", length)


func start_block(body: CharacterBody2D, dir: float) -> void:
	direction = dir
	push = block_push * dir
	body.velocity.x = push
	_enter("block", block_sec)


func start_heavy(body: CharacterBody2D, dir: float) -> void:
	direction = dir
	push = heavy_push * dir
	_air_time = 0.0
	body.velocity = Vector2(push, heavy_lift)
	_enter("impact", impact_sec)


func reset() -> void:
	push = 0.0
	cooldown = 0.0
	if phase != "":
		_enter("")


func tick_cooldown(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)


## Avanza la reacción y escribe la velocidad. Devuelve true mientras controla el cuerpo.
func tick(body: CharacterBody2D, delta: float, gravity: float, max_fall: float) -> bool:
	if phase == "":
		return false
	elapsed += delta
	match phase:
		"light", "block":
			push *= exp(-light_decay * delta)
			body.velocity.x = push
			_fall(body, delta, gravity, max_fall)
			if elapsed >= duration:
				push = 0.0
				body.velocity.x *= 0.3
				_enter("")
				return false
		"impact", "air", "fall":
			_air_time += delta
			push *= exp(-air_drag * delta)
			body.velocity.x = push
			_fall(body, delta, gravity, max_fall)
			if phase == "impact" and elapsed >= duration:
				_enter("air")
			elif phase == "air" and body.velocity.y > 0.0:
				_enter("fall")
			if phase != "impact" and body.is_on_floor() and body.velocity.y >= 0.0:
				_enter("down", down_sec)
			elif _air_time >= max_air_sec:
				# Sin suelo a tiempo devuelve el control en el aire.
				_finish(body)
				return false
		"down", "getup":
			push = move_toward(push, 0.0, ground_friction * delta)
			body.velocity.x = push
			_fall(body, delta, gravity, max_fall)
			if elapsed >= duration:
				if phase == "down":
					_enter("getup", getup_sec)
				else:
					_finish(body)
					return false
	return true


func _finish(body: CharacterBody2D) -> void:
	push = 0.0
	body.velocity.x = 0.0
	cooldown = knockdown_cooldown
	_enter("")


func _fall(body: CharacterBody2D, delta: float, gravity: float, max_fall: float) -> void:
	if body.is_on_floor() and body.velocity.y >= 0.0:
		body.velocity.y = 0.0
	else:
		body.velocity.y = minf(body.velocity.y + gravity * delta, max_fall)


static func clip_for(p: String) -> String:
	match p:
		"impact", "air":
			return "knockback"
		"fall":
			return "knockdown_fall"
		"down":
			return "knockdown"
		"getup":
			return "getup"
	return "hurt"


## Inclinación provisional hacia atrás (radianes) y elevación en píxeles.
static func pose_tilt(clip: String, t: float) -> Vector2:
	match clip:
		"hurt":
			return Vector2(0.16 * (1.0 - clampf(t / 0.22, 0.0, 1.0) * 0.6), 0.0)
		"knockback":
			return Vector2(lerpf(0.2, 0.7, clampf(t / 0.3, 0.0, 1.0)), 4.0)
		"knockdown_fall":
			return Vector2(lerpf(0.7, 1.3, clampf(t / 0.25, 0.0, 1.0)), 8.0)
		"knockdown":
			var bounce: float = maxf(sin(clampf(t / 0.15, 0.0, 1.0) * PI), 0.0) * 3.0
			return Vector2(1.45, 9.0 + bounce)
		"getup":
			return Vector2(lerpf(1.45, 0.0, ease(clampf(t / 0.3, 0.0, 1.0), 0.6)), lerpf(9.0, 0.0, clampf(t / 0.3, 0.0, 1.0)))
	return Vector2.ZERO
