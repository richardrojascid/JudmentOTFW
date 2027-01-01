class_name AliaLocomotionAnimator
extends RefCounted

## Máquina de fases visuales de locomoción. Lee velocidades y señales reales.
## No modifica la física ni bloquea la entrada.

signal phase_changed(previous: String, current: String)

const ANTICIPATION_SEC: float = 0.05
const IMPULSE_SEC: float = 0.08
const DOUBLE_JUMP_SEC: float = 0.3
const MIN_LAND_SPEED: float = 40.0
const LAND_SEC: float = 0.1
const RECOVER_SEC: float = 0.12
const START_SEC: float = 0.1
const TURN_SEC: float = 0.1
const BRAKE_MAX_SEC: float = 0.2
const MAX_TRANSIENT_SEC: float = 0.5
const RUN_ENTER: float = 118.0
const RUN_EXIT: float = 100.0
const MOVE_MIN: float = 10.0

var phase: String = "idle"
var phase_time: float = 0.0
var apex_threshold: float = 55.0
var land_strength: float = 0.0
var run_speed: float = 148.0
var gait: AliaGait

var _jump_time: float = -1.0
var _double_time: float = -1.0
var _land_time: float = -1.0
var _turn_time: float = -1.0
var _start_time: float = -1.0
var _brake_time: float = -1.0
var _was_moving: bool = false
var _was_running: bool = false
var _inertia: float = 0.0
var _last_vx: float = 0.0
var _air_time: float = 0.0


func reset() -> void:
	_jump_time = -1.0
	_double_time = -1.0
	_land_time = -1.0
	_turn_time = -1.0
	_start_time = -1.0
	_brake_time = -1.0
	_was_moving = false
	_was_running = false
	_inertia = 0.0
	_last_vx = 0.0
	_air_time = 0.0
	land_strength = 0.0
	_set_phase("idle")


func notify_jump(is_double: bool) -> void:
	_land_time = -1.0
	_turn_time = -1.0
	_start_time = -1.0
	_brake_time = -1.0
	if is_double:
		_double_time = 0.0
		_jump_time = -1.0
		_set_phase("double_jump")
	else:
		_jump_time = 0.0
		_double_time = -1.0
		_set_phase("jump_anticipation")


func notify_land(fall_speed: float) -> void:
	_jump_time = -1.0
	_double_time = -1.0
	if fall_speed < MIN_LAND_SPEED:
		# Contacto al aparecer o al bajar un escalón mínimo: sin pose de aterrizaje.
		return
	_land_time = 0.0
	_air_time = 0.0
	land_strength = clampf(fall_speed / 320.0, 0.25, 1.0)
	_set_phase("land")


func notify_turn() -> void:
	if _air_time <= 0.0 and absf(_last_vx) > 40.0:
		_turn_time = 0.0
		_start_time = -1.0
		_brake_time = -1.0


func update(delta: float, velocity: Vector2, on_floor: bool, move_input: float, move_state: String, idle_time: float) -> void:
	phase_time += delta
	_jump_time = _advance(_jump_time, delta, ANTICIPATION_SEC + IMPULSE_SEC)
	_double_time = _advance(_double_time, delta, DOUBLE_JUMP_SEC)
	_land_time = _advance(_land_time, delta, LAND_SEC + RECOVER_SEC)
	_turn_time = _advance(_turn_time, delta, TURN_SEC)
	_start_time = _advance(_start_time, delta, START_SEC)
	_brake_time = _advance(_brake_time, delta, BRAKE_MAX_SEC)

	var accel: float = (velocity.x - _last_vx) / maxf(delta, 0.001)
	_last_vx = velocity.x
	var target_inertia: float = clampf(accel / 1200.0, -1.0, 1.0)
	_inertia = lerpf(_inertia, target_inertia, clampf(delta * 14.0, 0.0, 1.0))

	var speed: float = absf(velocity.x)
	var wants_move: bool = absf(move_input) > 0.05
	if on_floor:
		if wants_move and not _was_moving and speed < 70.0 and _turn_time < 0.0:
			_start_time = 0.0
		if not wants_move and _was_moving and speed > 70.0:
			_brake_time = 0.0
		if wants_move or speed < 4.0:
			_brake_time = -1.0
	_was_moving = wants_move
	_air_time = 0.0 if on_floor else _air_time + delta
	if on_floor and _jump_time > ANTICIPATION_SEC and velocity.y >= 0.0:
		_jump_time = -1.0

	_set_phase(_resolve(velocity, on_floor, wants_move, move_state, idle_time))


func _resolve(velocity: Vector2, on_floor: bool, wants_move: bool, move_state: String, idle_time: float) -> String:
	match move_state:
		"DEAD":
			return "death"
		"HURT":
			return "hurt"
		"DASH":
			return "dash"
		"GLIDE":
			return "glide"
	if _jump_time >= 0.0 and velocity.y < 0.0:
		return "jump_anticipation" if _jump_time < ANTICIPATION_SEC else "jump_impulse"
	if not on_floor:
		if _double_time >= 0.0 and velocity.y < -apex_threshold:
			return "double_jump"
		if absf(velocity.y) <= apex_threshold:
			return "jump_apex"
		return "jump_rise" if velocity.y < 0.0 else "fall"
	var speed: float = absf(velocity.x)
	if _land_time >= 0.0:
		if _land_time < LAND_SEC:
			return "land"
		if not wants_move:
			return "land_recover"
		_land_time = -1.0
	if _turn_time >= 0.0:
		return "turn"
	if _brake_time >= 0.0:
		return "brake"
	if _start_time >= 0.0 and wants_move:
		return "start"
	_was_running = speed >= (RUN_EXIT if _was_running else RUN_ENTER)
	if _was_running:
		return "run"
	if speed > MOVE_MIN:
		return "walk"
	return "idle_alt" if idle_time > 2.4 else "idle"


## Desplazamiento provisional en píxeles enteros. x positivo = hacia delante.
func body_offset(facing: float) -> Vector2:
	var t: float = phase_time
	if (phase == "walk" or phase == "run") and gait != null:
		# El balanceo sigue el mismo fotograma que muestra el ciclo.
		t = (gait.frames + 0.001) / AliaAnimationLibrary.fps(phase)
	var offset: Vector2 = sample_offset(phase, t, land_strength)
	offset.x += roundf(_inertia * facing)
	return Vector2(roundf(offset.x) * facing, roundf(offset.y))


## Curva compartida por el juego y el laboratorio. Solo traslación, sin escalar ni rotar.
static func sample_offset(clip: String, t: float, strength: float = 1.0) -> Vector2:
	match clip:
		"start":
			return Vector2(2.0, 0.0)
		"walk":
			return Vector2(0.0, -1.0 if int(t * 7.0) % 4 == 2 else 0.0)
		"run":
			return Vector2(1.0, -1.0 if int(t * 20.0) % 12 == 3 else 0.0)
		"brake":
			return Vector2(-2.0 if t < 0.1 else -1.0, 0.0)
		"turn":
			return Vector2(-2.0, 0.0)
		"jump_anticipation":
			return Vector2(0.0, 2.0)
		"jump_impulse":
			return Vector2(0.0, -2.0)
		"jump_rise":
			return Vector2(0.0, -1.0)
		"jump_apex":
			return Vector2(0.0, -3.0)
		"fall":
			return Vector2(0.0, 1.0)
		"double_jump":
			return Vector2(0.0, -4.0 if t < 0.1 else -2.0)
		"land":
			return Vector2(0.0, 1.0 + roundf(strength))
		"land_recover":
			return Vector2(0.0, 1.0 if t < RECOVER_SEC * 0.6 else 0.0)
		"dash":
			return Vector2(3.0, 0.0)
		"glide":
			return Vector2(0.0, roundf(sin(t * 5.0)))
		"hurt":
			return Vector2(-2.0, 0.0)
	return Vector2.ZERO


func cadence(speed: float) -> float:
	if phase == "run" or phase == "walk":
		return AliaGait.rate(speed, run_speed) / AliaAnimationLibrary.fps(phase)
	return 1.0


func _advance(timer: float, delta: float, limit: float) -> float:
	if timer < 0.0:
		return -1.0
	var next: float = timer + delta
	return -1.0 if next >= minf(limit, MAX_TRANSIENT_SEC) else next


func _set_phase(next: String) -> void:
	if next == phase:
		return
	var previous: String = phase
	phase = next
	phase_time = 0.0
	phase_changed.emit(previous, next)
