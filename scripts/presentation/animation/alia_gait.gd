class_name AliaGait
extends RefCounted

## Ciclo de pasos gobernado por la distancia recorrida. La cadencia es proporcional
## a la velocidad real y cada pisada cae en el mismo fotograma del ciclo.

signal stepped(foot: int, strength: float)

## Distancia de un ciclo completo de cuatro fotogramas, en px lógicos.
## 54 px a 148 px/s equivale a los 11 fps del clip de carrera.
const STRIDE: float = 54.0
const FRAMES: int = 4
## Fotogramas de apoyo: run_3 planta el pie delantero y run_1 carga el trasero.
const CONTACTS: Array[int] = [1, 3]
const MIN_RATE: float = 0.25
const MAX_RATE: float = 1.6

## Avance acumulado en fotogramas del ciclo.
var frames: float = 0.0
var steps: int = 0
var foot: int = 0
var distance: float = 0.0


func reset() -> void:
	frames = 0.0
	distance = 0.0
	foot = 0


## Fotogramas del ciclo por segundo para una velocidad dada.
static func rate(speed: float, reference: float = 148.0) -> float:
	var s: float = clampf(absf(speed), reference * MIN_RATE, reference * MAX_RATE)
	return s / STRIDE * float(FRAMES)


func advance(delta: float, speed: float, reference: float = 148.0) -> void:
	if delta <= 0.0:
		return
	var before: int = int(floor(frames))
	var moved: float = rate(speed, reference) * minf(delta, 0.1)
	frames += moved
	distance += absf(speed) * delta
	var after: int = int(floor(frames))
	for f in range(before + 1, after + 1):
		var index: int = posmod(f, FRAMES)
		if CONTACTS.has(index):
			foot = CONTACTS.find(index)
			steps += 1
			stepped.emit(foot, clampf(absf(speed) / maxf(reference, 1.0), 0.4, 1.2))
	if frames > 4000.0:
		frames -= 4000.0


func frame() -> int:
	return posmod(int(floor(frames)), FRAMES)


## Fase en radianes: una vuelta por paso, con cero en cada apoyo.
func phase() -> float:
	return fposmod((frames - 1.0) * PI, TAU * 2.0)
