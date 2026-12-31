class_name AliaTurnController
extends RefCounted

## Lógica del giro corporal y de la transferencia de espada entre manos.
## La dirección pedida cambia en el mismo instante; el cuerpo lógico la sigue por partes.
## No bloquea la entrada ni toca la física o el combate.
##
## Ángulos en grados: +90 perfil derecho, 0 frente, -90 perfil izquierdo.
## Posiciones en px lógicos respecto a los pies, con x positivo a la derecha del mundo.

signal started(from_side: float, to_side: float)
signal transferred(from_hand: String, to_hand: String)
signal gesture_started(hand: String)
signal finished(interrupted: bool, reason: String)

const RIGHT: String = "right"
const LEFT: String = "left"
const STATES: PackedStringArray = ["idle", "lead", "transfer", "release", "settle", "gesture"]
## Fin de cada fase como fracción del giro.
const LEAD_END: float = 0.25
const SWAP_AT: float = 0.4
const TRANSFER_END: float = 0.55
const RELEASE_END: float = 0.8
const STAND_SEC: float = 0.16
const RUN_SEC: float = 0.12
const GESTURE_SEC: float = 0.7
const GESTURE_COOLDOWN: float = 6.0
const GESTURE_MAX_SPEED: float = 110.0
const RAPID_SEC: float = 0.45
## Parte: retraso relativo dentro del giro. La cabeza guía y las piernas cierran.
const PARTS: Dictionary = {"head": 0.0, "shoulders": 0.08, "arms": 0.12, "waist": 0.16, "legs": 0.22}
const PART_SPAN: float = 0.78
## Punto de encuentro de ambas manos y altura del gesto, respecto al eje del cuerpo.
const EXCHANGE: Vector2 = Vector2(0.0, -34.0)
const HAIR_FROM: Vector2 = Vector2(5.0, -54.0)
const HAIR_TO: Vector2 = Vector2(-3.0, -50.0)

var facing: float = 1.0
var from_side: float = 1.0
var state: String = "idle"
var progress: float = 1.0
var duration: float = STAND_SEC
var weapon_hand: String = RIGHT
var interrupt_reason: String = ""
var rapid: bool = false
var gesture_enabled: bool = true
var gesture_hand: String = ""
var gesture_progress: float = 0.0
var turns: int = 0
var transfers: int = 0
## Mano -> posición actual del anclaje.
var sockets: Dictionary = {RIGHT: Vector2.ZERO, LEFT: Vector2.ZERO}
## Ángulo de la hoja en radianes, en espacio de mundo.
var blade_angle: float = 0.0

var _from_yaw: Dictionary = {}
var _yaw: Dictionary = {}
var _from_sockets: Dictionary = {}
var _from_angle: float = 0.0
var _since_turn: float = 99.0
var _cooldown: float = 0.0
var _wants_gesture: bool = false
var _speed: float = 0.0
var _rest: Dictionary = {RIGHT: Vector2(1, -30), LEFT: Vector2(12, -30)}
var _rest_angle: float = 1.1


func _init() -> void:
	reset(1.0)


static func hand_for(side: float) -> String:
	return LEFT if side < 0.0 else RIGHT


static func other(hand: String) -> String:
	return LEFT if hand == RIGHT else RIGHT


func reset(side: float) -> void:
	facing = -1.0 if side < 0.0 else 1.0
	from_side = facing
	_cooldown = 0.0
	_since_turn = 99.0
	interrupt_reason = ""
	rapid = false
	_snap()


func is_turning() -> bool:
	return state != "idle" and state != "gesture"


func is_active() -> bool:
	return state != "idle"


func is_gesturing() -> bool:
	return state == "gesture"


func free_hand() -> String:
	return other(weapon_hand)


## Anclajes de reposo de la pose actual, en espacio de mundo.
func set_rest(armed: Vector2, free: Vector2, angle: float) -> void:
	var hand: String = hand_for(facing)
	_rest[hand] = armed
	_rest[other(hand)] = free
	_rest_angle = angle
	if state == "idle":
		_apply_rest()


## Pide una nueva dirección. `speed` acorta el giro en carrera.
func request(side: float, speed: float = 0.0, allow_gesture: bool = true) -> bool:
	var next: float = -1.0 if side < 0.0 else 1.0
	if next == facing:
		return false
	if is_active():
		finished.emit(true, "turn")
		interrupt_reason = "turn"
	else:
		interrupt_reason = ""
	rapid = _since_turn < RAPID_SEC
	_since_turn = 0.0
	from_side = facing
	facing = next
	_speed = absf(speed)
	duration = lerpf(STAND_SEC, RUN_SEC, clampf(_speed / 148.0, 0.0, 1.0))
	if rapid:
		duration *= 0.7
	for part: String in PARTS.keys():
		_from_yaw[part] = _yaw[part]
	_from_sockets = sockets.duplicate()
	_from_angle = blade_angle
	# Hasta que llegue la pose nueva se refleja el reposo anterior.
	var old: String = hand_for(from_side)
	var armed: Vector2 = _rest[old]
	var free: Vector2 = _rest[other(old)]
	_rest[hand_for(next)] = Vector2(-armed.x, armed.y)
	_rest[old] = Vector2(-free.x, free.y)
	_rest_angle = PI - _rest_angle
	_wants_gesture = allow_gesture and gesture_enabled and not rapid and _cooldown <= 0.0 and _speed < GESTURE_MAX_SPEED
	gesture_hand = ""
	gesture_progress = 0.0
	progress = 0.0
	state = "lead"
	turns += 1
	started.emit(from_side, facing)
	return true


## Corta el giro o el gesto y deja la espada en la mano de la dirección pedida.
func interrupt(reason: String) -> bool:
	if not is_active():
		return false
	interrupt_reason = reason
	_snap()
	finished.emit(true, reason)
	return true


func update(delta: float, speed: float = 0.0) -> void:
	if delta <= 0.0:
		return
	_since_turn += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_speed = absf(speed)
	if state == "idle":
		return
	if state == "gesture":
		if _speed >= GESTURE_MAX_SPEED:
			interrupt("run")
			return
		gesture_progress = minf(gesture_progress + delta / GESTURE_SEC, 1.0)
		_apply_rest()
		var reach: float = gesture_weight()
		var path: Vector2 = HAIR_FROM.lerp(HAIR_TO, smoothstep(0.25, 0.75, gesture_progress))
		path.x *= facing
		sockets[gesture_hand] = (_rest[gesture_hand] as Vector2).lerp(path, reach)
		if gesture_progress >= 1.0:
			_snap()
			finished.emit(false, "")
		return
	progress = minf(progress + delta / maxf(duration, 0.01), 1.0)
	for part: String in PARTS.keys():
		var lag: float = PARTS[part]
		_yaw[part] = lerpf(float(_from_yaw[part]), 90.0 * facing, smoothstep(lag, lag + PART_SPAN, progress))
	var target: String = hand_for(facing)
	if progress >= SWAP_AT and weapon_hand != target:
		var previous: String = weapon_hand
		weapon_hand = target
		transfers += 1
		transferred.emit(previous, target)
	if progress < LEAD_END:
		state = "lead"
	elif progress < TRANSFER_END:
		state = "transfer"
	elif progress < RELEASE_END:
		state = "release"
	else:
		state = "settle"
	for hand: String in [RIGHT, LEFT]:
		if progress < SWAP_AT:
			sockets[hand] = (_from_sockets[hand] as Vector2).lerp(EXCHANGE, smoothstep(0.0, SWAP_AT, progress))
		else:
			sockets[hand] = EXCHANGE.lerp(_rest[hand], smoothstep(SWAP_AT, 1.0, progress))
	# La hoja pasa por la vertical inferior para no barrer por encima de la cabeza.
	if progress < SWAP_AT:
		blade_angle = lerp_angle(_from_angle, PI * 0.5, smoothstep(0.0, SWAP_AT, progress))
	else:
		blade_angle = lerp_angle(PI * 0.5, _rest_angle, smoothstep(SWAP_AT, 1.0, progress))
	if progress >= 1.0:
		if _wants_gesture and _speed < GESTURE_MAX_SPEED:
			_snap()
			_begin_gesture()
		else:
			_snap()
			finished.emit(false, "")


## Lanza el gesto de la mano libre fuera de un giro.
func play_gesture() -> bool:
	if is_active():
		return false
	interrupt_reason = ""
	_begin_gesture()
	return true


func _begin_gesture() -> void:
	state = "gesture"
	gesture_hand = free_hand()
	gesture_progress = 0.0
	_cooldown = GESTURE_COOLDOWN
	gesture_started.emit(gesture_hand)


func gesture_weight() -> float:
	if state != "gesture":
		return 0.0
	return smoothstep(0.0, 0.3, gesture_progress) * (1.0 - smoothstep(0.7, 1.0, gesture_progress))


## Empuje que la mano libre transmite a los mechones, en espacio de mundo.
func hair_push() -> Vector2:
	if state != "gesture":
		return Vector2.ZERO
	var w: float = smoothstep(0.25, 0.6, gesture_progress) * (1.0 - smoothstep(0.7, 1.0, gesture_progress))
	return Vector2(-1.2 * facing, -0.3) * w


func yaw(part: String = "shoulders") -> float:
	return float(_yaw.get(part, 90.0 * facing))


## Vista lógica que corresponde a un ángulo.
static func view_for(angle: float) -> String:
	var a: float = absf(angle)
	if a < 22.5:
		return "front"
	if a < 67.5:
		return "three_quarter"
	return "side"


func view(part: String = "shoulders") -> String:
	return view_for(yaw(part))


## Lado hacia el que mira una parte.
func side_of(part: String = "shoulders") -> float:
	var a: float = yaw(part)
	return facing if is_zero_approx(a) else signf(a)


## Asentamiento visible tras el volteo: 1 al empezar y 0 al terminar, escalonado por parte.
func settle(part: String) -> float:
	if not is_turning():
		return 0.0
	var lag: float = float(PARTS.get(part, 0.0)) * 0.8
	return 1.0 - smoothstep(lag, lag + 0.7, progress)


func weapon_position() -> Vector2:
	return sockets[weapon_hand]


func _apply_rest() -> void:
	sockets[RIGHT] = _rest[RIGHT]
	sockets[LEFT] = _rest[LEFT]
	blade_angle = _rest_angle


func _snap() -> void:
	state = "idle"
	progress = 1.0
	weapon_hand = hand_for(facing)
	gesture_hand = ""
	gesture_progress = 0.0
	_wants_gesture = false
	for part: String in PARTS.keys():
		_yaw[part] = 90.0 * facing
		_from_yaw[part] = 90.0 * facing
	_apply_rest()
