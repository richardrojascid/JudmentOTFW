class_name JuicioSystem
extends Node

## Stub del sistema moral Juicio.
## Hechos confirmados: existe Juicio, basado en Expiación y Condena.
## V0.0.1 no define reglas, valores ni consecuencias.

var expiacion: int = 0
var condena: int = 0


func reset() -> void:
	expiacion = 0
	condena = 0
