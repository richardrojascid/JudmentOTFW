class_name AliaGait
extends RefCounted

## Ciclo de pasos gobernado por la distancia recorrida. La cadencia es proporcional
## a la velocidad real y cada pisada cae en el mismo fotograma del ciclo.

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
	var s: float = clampf(absf(speed), reference * MIN_RATE, reference * MAX_RATE)
	if absf(speed) >= reference * RUN_ENTER_RATIO:
		return s / RUN_STRIDE * float(RUN_FRAMES)
	return s / STRIDE * float(FRAMES)


func _cycle_frames() -> int:
	return RUN_FRAMES if run_cycle else FRAMES


func _cycle_contacts() -> Array[int]:
	return RUN_CONTACTS if run_cycle else CONTACTS


func advance(delta: float, speed: float, reference: float = 148.0) -> void:
	if delta <= 0.0:
		return
	var abs_speed: float = absf(speed)
	if abs_speed >= reference * RUN_ENTER_RATIO:
		run_cycle = true
	elif abs_speed < reference * RUN_EXIT_RATIO:
		run_cycle = false
	var before: int = int(floor(frames))
	var cycle_frames: int = _cycle_frames()
	var stride: float = RUN_STRIDE if run_cycle else STRIDE
	var clamped: float = clampf(abs_speed, reference * MIN_RATE, reference * MAX_RATE)
	var moved: float = (clamped / stride * float(cycle_frames)) * minf(delta, 0.1)
	frames += moved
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


## Fase en radianes: una vuelta por paso, con cero en cada apoyo.
func phase() -> float:
	if run_cycle:
		return fposmod(frames * (PI / 3.0), TAU * 2.0)
	return fposmod((frames - 1.0) * PI, TAU * 2.0)
