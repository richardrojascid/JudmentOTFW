class_name AliaIdleController
extends RefCounted

## Selector, temporizador e interrupciones de las tres animaciones de inactividad.
## La representación es provisional: desplaza regiones del sprite y añade plumas.

signal started(id: String)
signal finished(id: String, interrupted: bool)

const VARIATIONS: PackedStringArray = ["idle_variation_1", "idle_variation_2", "idle_variation_3"]
const DURATIONS: Dictionary = {"idle_variation_1": 4.0, "idle_variation_2": 4.0, "idle_variation_3": 3.6}
const FEATHER_AT: float = 1.1

var enabled: bool = true
var min_wait: float = 10.0
var max_wait: float = 18.0
var threat_radius: float = 180.0
var current: String = ""
var last: String = ""
var elapsed: float = 0.0
var waited: float = 0.0
var next_wait: float = 14.0
var interrupt_reason: String = ""
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()
	_roll()


func _roll() -> void:
	next_wait = rng.randf_range(min_wait, maxf(min_wait, max_wait))


func is_playing() -> bool:
	return current != ""


func remaining() -> float:
	return maxf(next_wait - waited, 0.0)


## Elige una variación distinta de la anterior.
func pick() -> String:
	var options: Array[String] = []
	for id: String in VARIATIONS:
		if id != last:
			options.append(id)
	return options[rng.randi_range(0, options.size() - 1)]


func play(id: String = "") -> String:
	if is_playing():
		interrupt("restart")
	current = id if DURATIONS.has(id) else pick()
	last = current
	elapsed = 0.0
	waited = 0.0
	interrupt_reason = ""
	started.emit(current)
	return current


## `blocker` vacío significa que ALIA está quieta y sin amenazas.
func update(delta: float, blocker: String) -> void:
	if not enabled:
		if is_playing():
			interrupt("disabled")
		return
	if blocker != "":
		interrupt(blocker)
		return
	if is_playing():
		elapsed += delta
		if elapsed >= duration(current):
			var done: String = current
			current = ""
			elapsed = 0.0
			waited = 0.0
			_roll()
			finished.emit(done, false)
		return
	waited += delta
	if waited >= next_wait:
		play()


func interrupt(reason: String) -> void:
	waited = 0.0
	if not is_playing():
		return
	var done: String = current
	current = ""
	elapsed = 0.0
	interrupt_reason = reason
	_roll()
	finished.emit(done, true)


static func duration(id: String) -> float:
	return float(DURATIONS.get(id, 0.0))


static func _env(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))


## Curvas de cada variación. Desplazamientos en px lógicos mirando a la derecha.
static func sample(id: String, t: float) -> Dictionary:
	var out: Dictionary = {"posture": Vector2.ZERO, "head": Vector2.ZERO, "hair": Vector2.ZERO, "wings": 0.0, "spread": 0.0, "look_back": false}
	match id:
		"idle_variation_1":
			# A: suelta el aire, baja hombros y cabeza y recoge las alas.
			var e: float = _env(t, 0.0, 0.9, 3.0, 4.0)
			out["posture"] = Vector2(0.5, 1.8) * e
			out["head"] = Vector2(0.5, 0.8) * e
			out["wings"] = -1.0 * e
			out["hair"] = Vector2(0.0, 1.5) * e
		"idle_variation_2":
			# B: sacude el cabello, mira atrás y vuelve al frente.
			var flick: float = _env(t, 0.1, 0.4, 1.0, 1.5)
			var swing: float = sin(t * 11.0) * flick
			var look: float = _env(t, 1.4, 1.8, 3.2, 3.8)
			out["head"] = Vector2(-0.9 * flick + 0.6 * look, -0.5 * flick)
			out["hair"] = Vector2(-2.5 * flick + 2.5 * swing, -2.0 * flick)
			out["posture"] = Vector2(0.4 * look, -0.4 * flick)
			out["look_back"] = t > 1.9 and t < 3.1
		"idle_variation_3":
			# C: recoge un instante, abre las alas, bate dos veces y suelta plumas.
			var gather: float = _env(t, 0.0, 0.35, 0.45, 0.7)
			var e3: float = _env(t, 0.5, 1.1, 2.6, 3.5)
			var beat: float = sin((t - 1.1) * 7.0) * _env(t, 1.1, 1.3, 2.2, 2.6)
			out["wings"] = -0.8 * gather + e3
			out["spread"] = (0.6 + 0.5 * beat) * e3
			out["posture"] = Vector2(0.0, 1.0 * gather - 1.0 * e3)
			out["head"] = Vector2(-0.3, -0.6) * e3
			out["hair"] = Vector2(-1.5, -1.0 + beat) * e3
	return out
