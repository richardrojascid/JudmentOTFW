class_name Damageable
extends Node

## Conecta hurtbox con salud y feedback. Reutilizable en jugador y enemigos.

signal damaged(amount: int, source_team: StringName)
signal healed(amount: int)

@export var hurtbox_path: NodePath
@export var health_path: NodePath

var _hurtbox: HurtboxComponent
var _health: HealthComponent
var _last_hitbox: HitboxComponent
var _last_applied_hit_id: int = 0


func _ready() -> void:
	if hurtbox_path != NodePath():
		_hurtbox = get_node_or_null(hurtbox_path) as HurtboxComponent
	if _hurtbox == null:
		for child in get_parent().get_children():
			if child is HurtboxComponent:
				_hurtbox = child
				break
	if health_path != NodePath():
		_health = get_node_or_null(health_path) as HealthComponent
	if _health == null:
		_health = get_parent().get_node_or_null("HealthComponent") as HealthComponent
	if _hurtbox != null:
		_hurtbox.hit_received.connect(_on_hit_received)


func apply_heal(amount: int) -> void:
	if _health == null or not _health.enabled:
		return
	var before := _health.current_health
	_health.heal(amount)
	var delta := _health.current_health - before
	if delta > 0:
		healed.emit(delta)


func last_hitbox() -> HitboxComponent:
	return _last_hitbox


func _on_hit_received(hitbox: HitboxComponent) -> void:
	if _health == null or not _health.enabled:
		return
	if hitbox == null:
		return
	var hit_token := hitbox.get_instance_id() + _health.current_health * 1000
	if hit_token == _last_applied_hit_id and hitbox.already_hit(_hurtbox):
		return
	_last_hitbox = hitbox
	var amount := maxi(hitbox.damage, 0)
	if amount <= 0:
		return
	var parent := get_parent()
	if parent != null and parent.has_method("modify_incoming_damage"):
		amount = int(parent.call("modify_incoming_damage", amount, hitbox))
	if amount <= 0:
		if parent != null and parent.has_method("on_perfect_defense"):
			parent.call("on_perfect_defense", hitbox)
		return
	_health.apply_damage(amount)
	_last_applied_hit_id = hit_token
	damaged.emit(amount, hitbox.team)
	if parent != null and parent.has_method("apply_knockback_from_hit"):
		parent.call("apply_knockback_from_hit", hitbox)
	if parent != null and parent.has_method("apply_stun_from_hit"):
		parent.call("apply_stun_from_hit", hitbox)
	if hitbox.damage > 0 and CombatFeedback != null:
		CombatFeedback.request_hitstop(maxf(hitbox.hitstop_sec, 0.03))
