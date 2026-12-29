class_name HurtboxComponent
extends Area2D

## Hurtbox receptora. V0.0.1 no aplica daño de combate real.

signal hit_received(hitbox: HitboxComponent)

@export var team: StringName = &"neutral"
@export var invulnerable: bool = true


func _ready() -> void:
	monitorable = true
	monitoring = false


func receive_hit(hitbox: HitboxComponent) -> void:
	if invulnerable or hitbox == null:
		return
	hit_received.emit(hitbox)


func set_invulnerable(value: bool) -> void:
	invulnerable = value
