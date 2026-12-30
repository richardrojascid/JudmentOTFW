class_name SecondarySpring
extends RefCounted

## Resorte amortiguado de un componente secundario (cabello, ala, faldón...).
## Unidades: píxeles lógicos, segundos y radianes. Se integra con paso fijo.

const STEP: float = 1.0 / 120.0

var id: String = ""
var group: String = ""
## Masa relativa: más masa responde más despacio a la misma fuerza.
var mass: float = 1.0
## Elasticidad (rigidez del resorte).
var stiffness: float = 60.0
var damping: float = 10.0
## Caída constante hacia abajo, en px.
var gravity: float = 0.0
## Respuesta a la aceleración del cuerpo.
var inertia: float = 1.0
## Arrastre por velocidad del cuerpo (px por px/s).
var drag: float = 0.02
var wind_gain: float = 2.0
var max_offset: float = 4.0
var max_rotation: float = 0.2
## Longitud del segmento, para convertir desplazamiento en giro.
var length: float = 20.0
## Balanceo propio en reposo (px) y su frecuencia (rad/s).
var sway: float = 0.0
var sway_rate: float = 1.5
var phase: float = 0.0
var breath_gain: float = 0.0
## Escala final aplicada por el perfil, el grupo y la intensidad global.
var gain: float = 1.0
## Fracción mínima de la amortiguación crítica.
var min_damping_ratio: float = 0.25
## Las piezas rígidas no oscilan.
var rigid: bool = false

var offset: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
var rotation: float = 0.0
## Desplazamiento pedido por una animación (inactividad, apertura de alas).
var bias: Vector2 = Vector2.ZERO


func configure(params: Dictionary) -> SecondarySpring:
	for key: String in params.keys():
		set(key, params[key])
	return self


func reset() -> void:
	offset = Vector2.ZERO
	velocity = Vector2.ZERO
	rotation = 0.0
	bias = Vector2.ZERO


func kick(amount: Vector2) -> void:
	if rigid:
		return
	velocity = (velocity + amount / maxf(mass, 0.1)).limit_length(400.0)


## `accel` es la aceleración del cuerpo. `external` suma fuerzas expresadas como desplazamiento.
func step(dt: float, body_velocity: Vector2, accel: Vector2, wind: Vector2, external: Vector2, stiffness_scale: float, damping_scale: float) -> void:
	if rigid or gain <= 0.0:
		offset = offset.move_toward(Vector2.ZERO, dt * 20.0)
		velocity = Vector2.ZERO
		rotation = 0.0
		return
	var limit: float = max_offset * minf(gain, 1.5)
	var target: Vector2 = -body_velocity * drag + wind * wind_gain + Vector2(0.0, gravity) + external + bias
	target = (target * gain).limit_length(limit)
	var m: float = maxf(mass, 0.1)
	var k: float = clampf(stiffness * stiffness_scale / m, 1.0, 900.0)
	# La amortiguación nunca baja de una fracción de la crítica: no hay oscilación perpetua.
	var critical: float = 2.0 * sqrt(k)
	var c: float = clampf(damping * damping_scale / m, critical * min_damping_ratio, critical * 1.5)
	var force: Vector2 = (target - offset) * k - velocity * c - accel * drag * inertia * 4.0 * gain
	velocity += force * dt
	offset += velocity * dt
	var dist: float = offset.length()
	if dist > limit:
		var n: Vector2 = offset / dist
		offset = n * limit
		var outward: float = velocity.dot(n)
		if outward > 0.0:
			velocity -= n * outward
	if not offset.is_finite() or not velocity.is_finite():
		reset()
	rotation = clampf(atan2(offset.x, maxf(length, 1.0)), -max_rotation, max_rotation)
