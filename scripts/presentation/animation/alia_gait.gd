class_name AliaGait
extends RefCounted

## Ciclo de pasos gobernado por la distancia recorrida. La cadencia sigue la
## velocidad real, sin saltos bruscos de fotogramas por segundo.

signal stepped(foot: int, strength: float)

## Distancia de un ciclo de caminar de cuatro fotogramas, en px lógicos.
const STRIDE: float = 54.0
const FRAMES: int = 4
## Fotogramas de apoyo del ciclo de caminar: run_3 planta y run_1 carga.
const CONTACTS: Array[int] = [1, 3]
## Carrera de 12 fotogramas a 20 fps y 148 px/s: 88.8 px por ciclo completo.
const RUN_FRAMES: int = 12
const RUN_STRIDE: float = 88.8
const RUN_CONTACTS: Array[int] = [0, 6]
## Fases de cada zancada: apoyo, cruce, impulso y vuelo. La segunda mitad cambia de pierna.
const RUN_SUPPORT: Array[int] = [0, 1, 6, 7, 11]
const RUN_CROSS: Array[int] = [2, 8]
const RUN_IMPULSE: Array[int] = [3, 9]
const RUN_FLIGHT: Array[int] = [4, 5, 10]
const RUN_ENTER_RATIO: float = 118.0 / 148.0
const RUN_EXIT_RATIO: float = 100.0 / 148.0
const MIN_RATE: float = 0.25
const MAX_RATE: float = 1.6

## Avance acumulado en fotogramas del ciclo. No se reinicia al cambiar la velocidad.
var frames: float = 0.0
var steps: int = 0
var foot: int = 0
var distance: float = 0.0
var run_cycle: bool = false


func reset() -> void:
	frames = 0.0
	distance = 0.0
	foot = 0
	run_cycle = false


## Fotogramas del ciclo por segundo para una velocidad dada.
static func rate(speed: float, reference: float = 148.0) -> float:
	var s: float = minf(absf(speed), reference * MAX_RATE)
	if s <= 0.0:
		return 0.0
	var walk_rate: float = s / STRIDE * float(FRAMES)
	var run_rate: float = s / RUN_STRIDE * float(RUN_FRAMES)
	var blend: float = smoothstep(reference * RUN_EXIT_RATIO, reference * RUN_ENTER_RATIO, s)
	return lerpf(walk_rate, run_rate, blend)


func _cycle_frames() -> int:
	return RUN_FRAMES if run_cycle else FRAMES


func _cycle_contacts() -> Array[int]:
	return RUN_CONTACTS if run_cycle else CONTACTS


func _stride() -> float:
	return RUN_STRIDE if run_cycle else STRIDE


func _set_run_cycle(want_run: bool) -> void:
	if want_run == run_cycle:
		return
	var old_frames: int = _cycle_frames()
	run_cycle = want_run
	var new_frames: int = _cycle_frames()
	var phase: float = fposmod(frames, float(old_frames)) / float(old_frames)
	frames = phase * float(new_frames)


func advance(delta: float, speed: float, reference: float = 148.0) -> void:
	if delta <= 0.0:
		return
	var abs_speed: float = absf(speed)
	if abs_speed >= reference * RUN_ENTER_RATIO:
		_set_run_cycle(true)
	elif abs_speed < reference * RUN_EXIT_RATIO:
		_set_run_cycle(false)
	var cycle_frames: int = _cycle_frames()
	var stride: float = _stride()
	var capped_speed: float = minf(abs_speed, reference * MAX_RATE)
	var before: int = int(floor(frames))
	## La fase sigue la distancia real. Un tick no reinicia el ciclo.
	if capped_speed > 0.0 and stride > 0.0:
		frames += capped_speed * delta / stride * float(cycle_frames)
	distance += abs_speed * delta
	var after: int = int(floor(frames))
	var contacts: Array[int] = _cycle_contacts()
	for f in range(before + 1, after + 1):
		var index: int = posmod(f, cycle_frames)
		if contacts.has(index):
			foot = contacts.find(index)
			steps += 1
			stepped.emit(foot, clampf(abs_speed / maxf(reference, 1.0), 0.4, 1.2))
	if frames > 4000.0:
		frames -= 4000.0


func frame() -> int:
	return posmod(int(floor(frames)), _cycle_frames())


## apoyo, cruce, impulso o vuelo del fotograma actual. Vacío fuera de carrera.
func stride_phase() -> String:
	if not run_cycle:
		return ""
	var index: int = frame()
	if RUN_FLIGHT.has(index):
		return "flight"
	if RUN_CROSS.has(index):
		return "cross"
	if RUN_IMPULSE.has(index):
		return "impulse"
	if RUN_SUPPORT.has(index):
		return "support"
	return "support"


## 0 = primera pierna, 1 = pierna opuesta. En vuelo conserva la pierna que impulsó.
func support_foot() -> int:
	if not run_cycle:
		return foot
	return 0 if frame() < 6 else 1


func is_flight() -> bool:
	return run_cycle and RUN_FLIGHT.has(frame())


func is_planted() -> bool:
	return run_cycle and not is_flight()


## Fase en radianes: una vuelta por paso, con cero en cada apoyo.
func phase() -> float:
	if run_cycle:
		return fposmod(frames * (PI / 3.0), TAU * 2.0)
	return fposmod((frames - 1.0) * PI, TAU * 2.0)
