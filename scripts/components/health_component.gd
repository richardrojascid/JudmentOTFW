class_name HealthComponent
extends Node

## Salud base. Desactivada en el marcador provisional de V0.0.1.

signal health_changed(current: int, maximum: int)
signal depleted

@export var max_health: int = 100
@export var enabled: bool = true

var current_health: int = 100


func _ready() -> void:
	current_health = max_health


func reset_health() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)


func heal(amount: int) -> void:
	if not enabled or amount <= 0:
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func apply_damage(amount: int) -> void:
	if not enabled:
		return
	current_health = max(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		depleted.emit()
