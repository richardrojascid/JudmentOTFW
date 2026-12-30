class_name AliaSecondaryMotion
extends RefCounted

## Canales de movimiento secundario. Calcula desplazamientos moderados con resortes
## amortiguados. Solo se ven cuando una capa artística se conecta al canal.

const CHANNELS: PackedStringArray = ["breath", "hair", "torso", "cloth", "wings", "feathers"]

## canal: [rigidez, amortiguación, arrastre por velocidad, respuesta al viento, límite px]
const TUNING: Dictionary = {
	"breath": [40.0, 12.0, 0.0, 0.0, 1.0],
	"hair": [60.0, 9.0, 0.025, 2.5, 4.0],
	"torso": [120.0, 16.0, 0.006, 0.0, 1.5],
	"cloth": [50.0, 8.0, 0.02, 2.0, 3.5],
	"wings": [70.0, 10.0, 0.012, 1.0, 3.0],
	"feathers": [30.0, 6.0, 0.03, 3.0, 5.0],
}

var intensity: float = 1.0
var wind: Vector2 = Vector2.ZERO

var _offsets: Dictionary = {}
var _velocities: Dictionary = {}
var _time: float = 0.0
var _last_velocity: Vector2 = Vector2.ZERO
var _exertion: float = 0.0


func _init() -> void:
	reset()


func reset() -> void:
	for channel: String in CHANNELS:
		_offsets[channel] = Vector2.ZERO
		_velocities[channel] = Vector2.ZERO
	_last_velocity = Vector2.ZERO
	_exertion = 0.0


func impulse(amount: Vector2) -> void:
	for channel: String in CHANNELS:
		if channel == "breath":
			continue
		var tune: Array = TUNING[channel]
		var current: Vector2 = _velocities[channel]
		_velocities[channel] = current + amount * float(tune[2]) * 40.0


func update(delta: float, velocity: Vector2, phase: String) -> void:
	if delta <= 0.0:
		return
	var step: float = minf(delta, 1.0 / 30.0)
	var accel: Vector2 = ((velocity - _last_velocity) / delta).limit_length(3000.0)
	_last_velocity = velocity
	var active: float = 1.0 if phase in ["run", "dash", "double_jump", "jump_impulse"] else 0.0
	_exertion = move_toward(_exertion, active, delta * (0.8 if active > 0.0 else 0.2))
	_time += delta * lerpf(1.6, 3.2, _exertion)
	var breath: float = sin(_time) * lerpf(0.6, 1.0, _exertion)
	_offsets["breath"] = Vector2(0.0, breath * intensity)

	var state_bias: Vector2 = Vector2.ZERO
	match phase:
		"jump_apex", "glide":
			state_bias = Vector2(0.0, -1.0)
		"land", "land_recover":
			state_bias = Vector2(0.0, 1.0)
		"hurt":
			state_bias = Vector2(0.0, 0.8)

	for channel: String in CHANNELS:
		if channel == "breath":
			continue
		var tune: Array = TUNING[channel]
		var stiffness: float = tune[0]
		var damping: float = tune[1]
		var drag: float = tune[2]
		var wind_gain: float = tune[3]
		var limit: float = tune[4]
		var target: Vector2 = -velocity * drag + wind * wind_gain + state_bias
		if channel == "torso":
			target.y += breath * 0.5
		if channel == "wings" and phase in ["double_jump", "jump_impulse"]:
			target.y += 2.0
		target = target.limit_length(limit) * intensity
		var offset: Vector2 = _offsets[channel]
		var vel: Vector2 = _velocities[channel]
		vel += ((target - offset) * stiffness - vel * damping - accel * drag * 4.0) * step
		offset = (offset + vel * step).limit_length(limit)
		_offsets[channel] = offset
		_velocities[channel] = vel


func offset(channel: String) -> Vector2:
	var value: Vector2 = _offsets.get(channel, Vector2.ZERO)
	return value


## Desplazamiento ajustado a la rejilla de píxeles.
func pixel_offset(channel: String) -> Vector2:
	return offset(channel).round()
