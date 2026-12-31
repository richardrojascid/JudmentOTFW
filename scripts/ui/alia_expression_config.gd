class_name AliaExpressionConfig
extends Resource

## Tiempos del retrato expresivo de ALIA.

@export var hurt_sec: float = 0.9
@export var victory_sec: float = 1.3
@export var attack_sec: float = 0.6
@export var surprise_sec: float = 0.8
## Tiempo mínimo que se mantiene una expresión antes de ceder a otra de menor prioridad.
@export var min_hold_sec: float = 0.35
@export var crossfade_sec: float = 0.12
## Espera antes de volver a sorprenderse.
@export var surprise_cooldown_sec: float = 2.0
@export var threat_radius: float = 150.0
@export var boss_threat_radius: float = 260.0
@export var critical_ratio: float = 0.25
