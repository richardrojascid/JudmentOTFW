class_name HealthComponent
extends Node

## Salud base. Desactivada en el marcador provisional de V0.0.1.

signal health_changed(current: int, maximum: int)
signal depleted

@export var max_health: int = 1
@export var enabled: bool = false

var current_health: int = 1


func _ready() -> void:
	current_health = max_health


func apply_damage(amount: int) -> void:
	if not enabled:
		return
	current_health = max(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		depleted.emit()
