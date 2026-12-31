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
			if hurtbox.get_parent() is Node2D:
				EventBus.combat_impact.emit(hurtbox.get_parent(), self, &"evaded", 0, contact_point(hurtbox))
			return
		hit_hurtbox.emit(hurtbox)
		EventBus.combat_hit_landed.emit(hurtbox.global_position, team)
		if hurtbox.hit_received.get_connections().is_empty() and CombatFeedback != null:
			CombatFeedback.request_hitstop(hitstop_sec)
		hurtbox.receive_hit(self)


static func world_rect(area: Area2D) -> Rect2:
	for child: Node in area.get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null and shape.shape != null:
			var r: Rect2 = shape.shape.get_rect()
			return Rect2(shape.global_position + r.position, r.size)
	return Rect2(area.global_position - Vector2(6, 6), Vector2(12, 12))


## Centro de la intersección entre el golpe y el cuerpo alcanzado.
func contact_point(hurtbox: HurtboxComponent) -> Vector2:
	var body: Rect2 = world_rect(hurtbox)
	var overlap: Rect2 = world_rect(self).intersection(body)
	return overlap.get_center() if overlap.has_area() else body.get_center()
