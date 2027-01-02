class_name AliaSecondaryMotion
extends RefCounted

## SecondaryMotionController de ALIA. Agrupa resortes independientes por componente,
## la respiración y los ganchos de alas. Los desplazamientos están en espacio de mundo
## (x positivo a la derecha) y en píxeles lógicos. No altera la física del personaje.

signal wing_event(kind: String, strength: float)

const CHANNELS: PackedStringArray = ["breath", "hair", "hair_mid", "hair_tip", "hair_front", "torso", "chest", "cloth", "cape", "ribbons", "straps", "accessories", "wings", "feathers", "armor"]
const GROUPS: PackedStringArray = ["hair", "torso", "chest", "wings", "cloth"]
## Máximo tiempo simulado en un fotograma, para absorber tirones.
const MAX_FRAME: float = 0.1
const TORSO_LIMIT: float = 1.2
## Recorrido del pecho con intensidad 1 y tope absoluto que impone la armadura.
const CHEST_LIMIT: float = 1.2
const CHEST_HARD_LIMIT: float = 1.6
## La armadura contiene más el movimiento horizontal del pecho.
const CHEST_SIDE_SCALE: float = 0.6
## Tramos del cabello, de la raíz a la punta, y segundos que retienen la inercia tras un giro.
const HAIR_CHAIN: PackedStringArray = ["hair", "hair_mid", "hair_tip"]
const HAIR_HOLD: Dictionary = {"hair": 0.12, "hair_mid": 0.22, "hair_tip": 0.32, "hair_front": 0.08}

## id: parámetros independientes de cada componente.
const COMPONENTS: Dictionary = {
	"hair": {"group": "hair", "mass": 1.0, "stiffness": 55.0, "damping": 7.5, "gravity": 0.3, "inertia": 1.0, "drag": 0.022, "wind_gain": 2.4, "max_offset": 4.0, "max_rotation": 0.22, "length": 20.0, "sway": 0.7, "sway_rate": 1.7, "breath_gain": 0.35},
	"hair_mid": {"group": "hair", "mass": 1.1, "stiffness": 45.0, "damping": 6.5, "gravity": 0.3, "inertia": 1.1, "drag": 0.024, "wind_gain": 2.6, "max_offset": 4.5, "max_rotation": 0.25, "length": 24.0, "sway": 0.9, "sway_rate": 1.7, "phase": -0.7, "breath_gain": 0.3},
	"hair_tip": {"group": "hair", "mass": 1.2, "stiffness": 36.0, "damping": 5.5, "gravity": 0.4, "inertia": 1.2, "drag": 0.026, "wind_gain": 3.0, "max_offset": 5.0, "max_rotation": 0.3, "length": 28.0, "sway": 1.1, "sway_rate": 1.7, "phase": -1.4, "breath_gain": 0.25},
	"hair_front": {"group": "hair", "mass": 0.7, "stiffness": 90.0, "damping": 10.0, "gravity": 0.1, "inertia": 0.8, "drag": 0.01, "wind_gain": 1.2, "max_offset": 1.5, "max_rotation": 0.15, "length": 8.0, "sway": 0.25, "sway_rate": 2.1, "phase": 0.8, "breath_gain": 0.15},
	"torso": {"group": "torso", "mass": 2.0, "stiffness": 260.0, "damping": 30.0, "inertia": 0.8, "drag": 0.004, "wind_gain": 0.0, "max_offset": 1.2, "max_rotation": 0.05, "length": 30.0},
	"chest": {"group": "chest", "mass": 1.0, "stiffness": 200.0, "damping": 12.5, "min_damping_ratio": 0.3, "inertia": 1.0, "drag": 0.0012, "wind_gain": 0.0, "max_offset": CHEST_LIMIT, "max_rotation": 0.04, "length": 12.0, "breath_gain": 0.6},
	"cloth": {"group": "cloth", "mass": 1.3, "stiffness": 50.0, "damping": 7.5, "gravity": 0.4, "inertia": 1.0, "drag": 0.02, "wind_gain": 2.2, "max_offset": 3.5, "max_rotation": 0.2, "length": 20.0, "sway": 0.5, "sway_rate": 1.4, "phase": 1.0},
	"cape": {"group": "cloth", "mass": 1.8, "stiffness": 45.0, "damping": 9.0, "gravity": 0.6, "inertia": 1.0, "drag": 0.022, "wind_gain": 2.4, "max_offset": 4.0, "max_rotation": 0.2, "length": 30.0, "sway": 0.4, "sway_rate": 1.1},
	"ribbons": {"group": "cloth", "mass": 0.6, "stiffness": 30.0, "damping": 4.0, "gravity": 0.2, "inertia": 1.3, "drag": 0.028, "wind_gain": 3.2, "max_offset": 5.0, "max_rotation": 0.35, "length": 18.0, "sway": 0.9, "sway_rate": 2.3, "phase": 2.0},
	"straps": {"group": "cloth", "mass": 1.0, "stiffness": 110.0, "damping": 12.0, "gravity": 0.2, "inertia": 0.8, "drag": 0.008, "wind_gain": 0.5, "max_offset": 1.5, "max_rotation": 0.15, "length": 10.0},
	"accessories": {"group": "cloth", "mass": 1.5, "stiffness": 120.0, "damping": 9.0, "gravity": 0.3, "inertia": 1.2, "drag": 0.006, "wind_gain": 0.2, "max_offset": 1.5, "max_rotation": 0.2, "length": 8.0},
	"wings": {"group": "wings", "mass": 1.6, "stiffness": 90.0, "damping": 13.0, "gravity": 0.0, "inertia": 0.9, "drag": 0.012, "wind_gain": 1.0, "max_offset": 3.0, "max_rotation": 0.14, "length": 24.0, "sway": 0.35, "sway_rate": 1.2, "phase": 0.5, "breath_gain": 0.9},
	"feathers": {"group": "wings", "mass": 0.6, "stiffness": 28.0, "damping": 4.0, "gravity": 0.1, "inertia": 1.2, "drag": 0.026, "wind_gain": 3.0, "max_offset": 5.0, "max_rotation": 0.3, "length": 16.0, "sway": 0.6, "sway_rate": 3.1, "phase": 0.3},
	"armor": {"group": "torso", "rigid": true, "max_offset": 0.0, "max_rotation": 0.0},
}

## evento: [impulso x hacia delante, impulso y, apertura de alas]
const EVENTS: Dictionary = {
	"start": [-10.0, 4.0, 0.0],
	"brake": [28.0, 6.0, 0.3],
	"turn": [-30.0, -6.0, 0.2],
	"jump_impulse": [0.0, 30.0, 0.6],
	"double_jump": [0.0, 42.0, 1.0],
	"land": [0.0, 40.0, 0.4],
	"dash": [-40.0, 0.0, -0.6],
	"attack": [-24.0, 12.0, 0.5],
	"attack_heavy": [-36.0, 20.0, 0.9],
	"hurt": [-30.0, 14.0, -0.5],
	"knockdown": [-46.0, 28.0, -0.8],
	"knockdown_land": [0.0, 48.0, 0.5],
}

## evento: impulso propio del pecho [x hacia delante, y].
const CHEST_EVENTS: Dictionary = {
	"start": [-18.0, 18.0],
	"brake": [24.0, 14.0],
	"turn": [-22.0, 16.0],
	"jump_impulse": [0.0, 26.0],
	"double_jump": [0.0, 32.0],
	"land": [0.0, 34.0],
	"dash": [-28.0, 8.0],
	"attack": [-20.0, 18.0],
	"attack_heavy": [-26.0, 26.0],
	"hurt": [-22.0, 16.0],
	"knockdown": [-30.0, 24.0],
	"knockdown_land": [0.0, 38.0],
}

var enabled: bool = true
var intensity: float = 1.0
var elasticity: float = 1.0
var damping: float = 1.0
var wind: Vector2 = Vector2.ZERO
var wind_scale: float = 1.0
## Escala del perfil de rendimiento o de la preferencia del jugador.
var quality_scale: float = 1.0
var group_gain: Dictionary = {"hair": 1.0, "torso": 1.0, "chest": 1.0, "wings": 1.0, "cloth": 1.0}
## Amortiguación propia del pecho, además de la global.
var chest_damping: float = 1.0
## Fase del paso en radianes, fijada por el ciclo real. Negativa = reloj propio.
var gait_phase: float = -1.0
## Balanceo de hombros y cadera en el paso actual (-1..1).
var gait_swing: float = 0.0
var breathing: AliaBreathing = AliaBreathing.new()
var facing: float = 1.0
## Apertura de alas: -1 plegadas, 0 reposo, 1 abiertas.
var wing_open: float = 0.0
var wing_open_target: float = 0.0
var wing_override: float = 0.0
var glide_amount: float = 0.0
var time: float = 0.0

var _springs: Dictionary = {}
var _order: Array[SecondarySpring] = []
var _last_velocity: Vector2 = Vector2.ZERO
var _accumulator: float = 0.0
var _flap_left: float = 0.0
var _flap_strength: float = 0.0
var _burst_open: float = 0.0
var _gait: float = 0.0
var _last_state: String = ""
var _hold: Dictionary = {}
var _hold_left: float = 0.0
var _hold_age: float = 0.0
var _stride: float = 0.0


func _init() -> void:
	for id: String in COMPONENTS.keys():
		var spring: SecondarySpring = SecondarySpring.new().configure(COMPONENTS[id])
		spring.id = id
		_springs[id] = spring
		_order.append(spring)
	reset()


func reset() -> void:
	for spring: SecondarySpring in _order:
		spring.reset()
	_last_velocity = Vector2.ZERO
	_accumulator = 0.0
	_flap_left = 0.0
	_burst_open = 0.0
	wing_open = 0.0
	wing_open_target = 0.0
	wing_override = 0.0
	glide_amount = 0.0
	_last_state = ""
	_hold.clear()
	_hold_left = 0.0
	_stride = 0.0
	gait_phase = -1.0
	gait_swing = 0.0
	breathing.reset()


func spring(id: String) -> SecondarySpring:
	return _springs.get(id) as SecondarySpring


func effective_gain() -> float:
	return intensity * quality_scale if enabled else 0.0


func is_active() -> bool:
	return effective_gain() > 0.001


func impulse(amount: Vector2) -> void:
	if not is_active():
		return
	for s: SecondarySpring in _order:
		s.kick(amount * minf(s.drag * 25.0 + 0.15, 1.0) * s.mass * 0.8)


## Respuesta a un evento de locomoción o combate.
func notify(event: String, strength: float = 1.0) -> void:
	if event in ["attack", "attack_heavy", "hurt", "knockdown", "knockdown_land"]:
		breathing.notify_combat()
	if not EVENTS.has(event) or not is_active():
		return
	var e: Array = EVENTS[event]
	var kick: Vector2 = Vector2(float(e[0]) * facing, float(e[1])) * strength
	for s: SecondarySpring in _order:
		if s.group == "chest":
			var c: Array = CHEST_EVENTS.get(event, [0.0, 0.0])
			s.kick(Vector2(float(c[0]) * facing, float(c[1])) * clampf(strength, 0.0, 1.5) * s.mass)
			continue
		var share: float = 0.6 if s.group == "torso" else clampf(s.max_offset / 4.0, 0.3, 1.2)
		if event == "turn" and HAIR_HOLD.has(s.id):
			# Con impulso previo manda la inercia; desde el reposo manda el latigazo.
			share *= 1.0 - clampf(s.offset.length() / 2.0, 0.0, 0.85)
		s.kick(kick * share * s.mass)
	_burst_open = clampf(float(e[2]) * strength, -1.0, 1.0)
	if event == "double_jump":
		flap(1.0)


## Cambia de lado. El desplazamiento en mundo se conserva y se añade un latigazo.
func set_facing(side: float) -> void:
	var next: float = -1.0 if side < 0.0 else 1.0
	if next == facing:
		return
	facing = next
	if is_active():
		# Cada tramo recuerda dónde estaba en el mundo antes del giro.
		for id: String in HAIR_HOLD.keys():
			_hold[id] = offset(id)
		_hold_age = 0.0
		_hold_left = float(HAIR_HOLD["hair_tip"])
	notify("turn")


## Peso con el que un tramo del cabello conserva la inercia previa al giro.
func hair_hold(id: String) -> float:
	if _hold_left <= 0.0:
		return 0.0
	if not HAIR_HOLD.has(id):
		return 0.0
	var span: float = HAIR_HOLD[id]
	return 1.0 - smoothstep(span * 0.4, span, _hold_age)


## Pisada: el apoyo empuja hacia abajo pecho, cabello y ropa.
func footstep(strength: float = 1.0) -> void:
	if not is_active():
		return
	var k: float = clampf(strength, 0.0, 1.3)
	var chest: SecondarySpring = spring("chest")
	chest.kick(Vector2(0.0, 24.0) * k * chest.mass)
	spring("hair_mid").kick(Vector2(0.0, 8.0) * k)
	spring("hair_tip").kick(Vector2(0.0, 10.0) * k)
	spring("hair_front").kick(Vector2(0.0, 8.0) * k)
	spring("cloth").kick(Vector2(0.0, 8.0) * k)
	spring("accessories").kick(Vector2(0.0, 10.0) * k)


# --- Ganchos de alas para aleteo, planeo y poderes aéreos ---

func flap(strength: float = 1.0) -> void:
	_flap_left = 0.45
	_flap_strength = clampf(strength, 0.0, 1.5)
	wing_event.emit("flap", _flap_strength)


func set_glide(amount: float) -> void:
	var next: float = clampf(amount, 0.0, 1.0)
	if next != glide_amount:
		glide_amount = next
		wing_event.emit("glide", next)


func air_power(strength: float = 1.0) -> void:
	_burst_open = 1.0
	flap(1.5 * strength)
	impulse(Vector2(-facing * 40.0, -30.0) * strength)
	wing_event.emit("air_power", strength)


func update(delta: float, velocity: Vector2, state: String) -> void:
	if delta <= 0.0:
		return
	var frame: float = minf(delta, MAX_FRAME)
	var gain: float = effective_gain()
	breathing.update(frame, state in ["run", "dash", "double_jump", "jump_impulse"])
	if not is_active():
		for s: SecondarySpring in _order:
			s.offset = Vector2.ZERO
			s.velocity = Vector2.ZERO
			s.rotation = 0.0
		wing_open = 0.0
		_hold_left = 0.0
		gait_swing = 0.0
		_last_velocity = velocity
		return
	time += frame
	if state != _last_state:
		if state == "glide" or _last_state == "glide":
			set_glide(1.0 if state == "glide" else 0.0)
		_last_state = state

	var accel: Vector2 = ((velocity - _last_velocity) / maxf(delta, 1.0 / 240.0)).limit_length(2500.0)
	_last_velocity = velocity
	var gust: float = 0.75 + 0.25 * sin(time * 0.9) + 0.15 * sin(time * 2.3)
	var air: Vector2 = wind * wind_scale * gust
	var breath: float = breathing.value * minf(gain, 1.5)

	var bias: Vector2 = Vector2.ZERO
	var torso_bias: Vector2 = Vector2.ZERO
	var open: float = 0.0
	var chest_bias: Vector2 = Vector2.ZERO
	gait_swing = 0.0
	if _hold_left > 0.0:
		_hold_age += frame
		_hold_left = maxf(_hold_left - frame, 0.0)
	match state:
		"walk", "run":
			# El ciclo dibujado ya trae el paso. Aquí solo queda la inercia de resortes
			# y la pisada real; no se suma otro balanceo, escala ni seno de zancada.
			if gait_phase >= 0.0:
				_gait = gait_phase
			else:
				var rate: float = 11.0 if state == "run" else 7.0
				_gait += frame * rate * PI * 0.5
				_stride += frame * rate * 0.5
				if _stride >= 1.0:
					_stride -= 1.0
					footstep(1.0 if state == "run" else 0.6)
			gait_swing = 0.0
			# El torso se inclina con la marcha. No hay seno vertical ni escala del sprite.
			torso_bias = Vector2(0.28 * facing, 0.0)
			bias = Vector2.ZERO
			open = -0.35 if state == "run" else -0.1
		"brake":
			torso_bias = Vector2(0.5 * facing, 0.3)
			chest_bias = Vector2(0.4 * facing, 0.2)
		"turn":
			torso_bias = Vector2(-0.3 * facing, 0.3)
		"jump_rise", "jump_impulse":
			open = 0.3
		"jump_apex":
			bias = Vector2(0.0, -0.8)
			open = 0.5
		"fall":
			torso_bias = Vector2(0.0, -0.3)
			chest_bias = Vector2(0.0, -clampf(0.3 + velocity.y * 0.0012, 0.3, 0.7))
			open = 0.4
		"glide":
			bias = Vector2(0.0, -1.0)
		"land", "land_recover":
			bias = Vector2(0.0, 0.8)
			torso_bias = Vector2(0.0, 0.7)
			chest_bias = Vector2(0.0, 0.3)
		"dash":
			torso_bias = Vector2(0.6 * facing, 0.2)
			chest_bias = Vector2(-0.5 * facing, 0.1)
			open = -0.8
		"hurt":
			# El atlas ya trae el gesto. Aquí solo queda la inercia de cabello, alas, tela y pecho.
			bias = Vector2(-0.35 * facing, 0.25)
			torso_bias = Vector2(-0.35 * facing, 0.15)
			chest_bias = Vector2(-0.25 * facing, 0.2)
			open = -0.25
		"knockback":
			bias = Vector2(-0.8 * facing, -0.7)
			torso_bias = Vector2(-0.4 * facing, -0.2)
			chest_bias = Vector2(-0.3 * facing, -0.15)
			open = 0.35
		"knockdown_fall":
			bias = Vector2(-0.4 * facing, -1.0)
			torso_bias = Vector2(-0.2 * facing, -0.25)
			chest_bias = Vector2(0.0, -clampf(0.3 + velocity.y * 0.0012, 0.3, 0.7))
			open = 0.45
		"knockdown":
			bias = Vector2(0.0, 0.9)
			torso_bias = Vector2(0.0, 0.45)
			chest_bias = Vector2(0.0, 0.35)
			open = -0.4
		"getup":
			bias = Vector2(0.2 * facing, 0.3)
			torso_bias = Vector2(0.15 * facing, 0.2)
			chest_bias = Vector2(0.1 * facing, 0.15)
			open = -0.1
		"light_1", "light_2", "light_3", "heavy", "air", "down", "counter", "execute":
			torso_bias = Vector2(0.5 * facing, 0.3)
			chest_bias = Vector2(0.3 * facing, 0.2)
			open = 0.3
	if glide_amount > 0.0:
		open = maxf(open, glide_amount)

	_burst_open = move_toward(_burst_open, 0.0, frame * 2.5)
	wing_open_target = clampf(open + _burst_open + wing_override, -1.0, 1.0)
	wing_open = lerpf(wing_open, wing_open_target, 1.0 - exp(-frame * 8.0))

	var flap_y: float = 0.0
	if _flap_left > 0.0:
		_flap_left = maxf(_flap_left - frame, 0.0)
		flap_y = sin((0.45 - _flap_left) / 0.45 * TAU) * 2.5 * _flap_strength

	for s: SecondarySpring in _order:
		s.gain = gain * float(group_gain.get(s.group, 1.0))
		if s.group == "chest":
			s.gain = minf(s.gain, CHEST_HARD_LIMIT / maxf(s.max_offset, 0.01))

	_accumulator += frame
	var steps: int = 0
	while _accumulator >= SecondarySpring.STEP - 0.00001:
		_accumulator -= SecondarySpring.STEP
		steps += 1
	for s: SecondarySpring in _order:
		var ext: Vector2
		if s.group == "chest":
			ext = chest_bias
			ext.y -= breathing.value * s.breath_gain
			ext.x += breathing.value * s.breath_gain * 0.3 * facing
			for _i in steps:
				s.step(SecondarySpring.STEP, velocity, accel, air, ext, elasticity, damping * chest_damping)
			continue
		if s.group == "torso":
			ext = torso_bias
			ext.y -= breathing.value * s.breath_gain
		else:
			var wave: float = sin(time * s.sway_rate + s.phase)
			ext = bias + Vector2(wave * s.sway, cos(time * s.sway_rate * 0.7 + s.phase) * s.sway * 0.4)
			ext.y -= breath / maxf(gain, 0.01) * s.breath_gain
			if s.group == "wings":
				ext.y += flap_y
			if s.id == "hair_mid":
				ext += (spring("hair").offset - s.offset) * 0.3
			elif s.id == "hair_tip":
				ext += (spring("hair_mid").offset - s.offset) * 0.3
			elif s.id == "hair_front":
				ext += (spring("hair").offset * 0.3 - s.offset) * 0.2
		var hold: float = hair_hold(s.id) if _hold_left > 0.0 else 0.0
		if hold > 0.0:
			# Mientras dura la retención, el arrastre nuevo entra de forma gradual.
			var kept: Vector2 = _hold[s.id]
			var held: Vector2 = (kept - Vector2(0.0, s.gravity) - air * s.wind_gain) / maxf(s.gain, 0.01)
			var now: Vector2 = ext - velocity * s.drag
			ext = now.lerp(held, hold)
			for _i in steps:
				s.step(SecondarySpring.STEP, Vector2.ZERO, accel * (1.0 - hold), air, ext, elasticity, damping)
			continue
		for _i in steps:
			s.step(SecondarySpring.STEP, velocity, accel, air, ext, elasticity, damping)


func offset(channel: String) -> Vector2:
	if channel == "breath":
		return Vector2(0.0, breathing.value * minf(effective_gain(), 1.5))
	var s: SecondarySpring = spring(channel)
	return s.offset if s != null else Vector2.ZERO


func rotation(channel: String) -> float:
	var s: SecondarySpring = spring(channel)
	return s.rotation if s != null else 0.0


## Desplazamiento del torso visible: resorte más respiración, siempre acotado.
func torso_offset() -> Vector2:
	var g: float = float(group_gain.get("torso", 1.0))
	var total: Vector2 = offset("torso") - offset("breath") * minf(g, 1.5)
	return total.limit_length(TORSO_LIMIT * 1.5 if g * effective_gain() > 1.0 else TORSO_LIMIT)


## Desplazamiento visible del pecho respecto al torso, contenido por la armadura.
func chest_offset() -> Vector2:
	var v: Vector2 = offset("chest")
	return Vector2(v.x * CHEST_SIDE_SCALE, v.y).limit_length(CHEST_HARD_LIMIT)


## Desplazamiento ajustado a la rejilla de píxeles.
func pixel_offset(channel: String) -> Vector2:
	return offset(channel).round()
