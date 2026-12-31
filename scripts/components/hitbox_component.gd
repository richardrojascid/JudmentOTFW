class_name HitboxComponent
extends Area2D

## Hitbox de combate. Cada activación aplica daño una sola vez por hurtbox.

signal hit_hurtbox(hurtbox: HurtboxComponent)

@export var damage: int = 0
@export var knockback_x: float = 0.0
@export var knockback_y: float = 0.0
@export var stun_sec: float = 0.0
@export var hitstop_sec: float = 0.04
@export var team: StringName = &"neutral"
@export var active: bool = false
@export var attack_kind: StringName = &""

## Golpe pesado: derriba a ALIA.
@export var knockdown: bool = false

var _hit_ids: Dictionary = {}
var activation_id: int = 0


func _ready() -> void:
	# El alta puede ocurrir dentro de una señal de impacto; el estado de física se aplaza.
	set_deferred("monitoring", active)
	set_deferred("monitorable", false)
	area_entered.connect(_on_area_entered)


func set_active(value: bool) -> void:
	active = value
	monitoring = value
	_hit_ids.clear()
	if value:
		activation_id += 1
		call_deferred("_scan_overlaps")


func already_hit(hurtbox: HurtboxComponent) -> bool:
	if hurtbox == null:
		return false
	return _hit_ids.has(hurtbox.get_instance_id())


func _scan_overlaps() -> void:
	if not active or not monitoring:
		return
	for area in get_overlapping_areas():
		_try_hit(area)


func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)


func _try_hit(area: Area2D) -> void:
	if not active:
		return
	if area is HurtboxComponent:
		var hurtbox := area as HurtboxComponent
		if hurtbox.team == team:
			return
		var hurt_id := hurtbox.get_instance_id()
		if _hit_ids.has(hurt_id):
			return
		_hit_ids[hurt_id] = true
		if hurtbox.invulnerable:
			return
		hit_hurtbox.emit(hurtbox)
		if CombatFeedback != null:
			CombatFeedback.request_hitstop(hitstop_sec)
		EventBus.combat_hit_landed.emit(hurtbox.global_position, team)
		hurtbox.receive_hit(self)
