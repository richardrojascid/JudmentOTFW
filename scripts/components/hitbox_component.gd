class_name HitboxComponent
extends Area2D

## Hitbox de combate. V0.0.1 solo deja el componente; no hay ataques activos.

signal hit_hurtbox(hurtbox: HurtboxComponent)

@export var damage: int = 0
@export var knockback_x: float = 0.0
@export var team: StringName = &"neutral"
@export var active: bool = false


func _ready() -> void:
	monitoring = active
	monitorable = false
	area_entered.connect(_on_area_entered)


func set_active(value: bool) -> void:
	active = value
	monitoring = value


func _on_area_entered(area: Area2D) -> void:
	if not active:
		return
	if area is HurtboxComponent:
		var hurtbox := area as HurtboxComponent
		if hurtbox.team == team:
			return
		hit_hurtbox.emit(hurtbox)
		if CombatFeedback != null:
			CombatFeedback.request_hitstop(0.04)
		EventBus.combat_hit_landed.emit(hurtbox.global_position, team)
		hurtbox.receive_hit(self)
