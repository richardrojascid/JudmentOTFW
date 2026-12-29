class_name AliaCombat
extends Node

## Combate v1 de ALIA: combo ligero, pesado, aéreo, esquiva, bloqueo y contraataque preliminar.

signal attack_started(kind: StringName)
signal attack_finished(kind: StringName)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

@export var combat_config: CombatConfig
@export var owner_body_path: NodePath

@onready var light_hitbox: HitboxComponent = $AttackHitboxes/LightHitbox
@onready var heavy_hitbox: HitboxComponent = $AttackHitboxes/HeavyHitbox
@onready var air_hitbox: HitboxComponent = $AttackHitboxes/AirHitbox

var _owner: CharacterBody2D
var _phase: Phase = Phase.IDLE
var _phase_timer: float = 0.0
var _current_kind: StringName = &""
var _combo_index: int = 0
var _combo_timer: float = 0.0
var _blocking: bool = false
var _dodging: bool = false
var _counter_window: float = 0.0
var _facing: float = 1.0


func _ready() -> void:
	if combat_config == null:
		combat_config = load("res://data/player/alia_combat_default.tres") as CombatConfig
	if owner_body_path != NodePath():
		_owner = get_node_or_null(owner_body_path) as CharacterBody2D
	if _owner == null:
		_owner = get_parent() as CharacterBody2D
	_deactivate_all_hitboxes()


func _physics_process(delta: float) -> void:
	_combo_timer = maxf(_combo_timer - delta, 0.0)
	_counter_window = maxf(_counter_window - delta, 0.0)
	if _phase != Phase.IDLE:
		_phase_timer -= delta
		_update_phase()
	if _owner != null and _owner.has_method("get_facing_sign"):
		_facing = float(_owner.call("get_facing_sign"))


func can_accept_movement_input() -> bool:
	return _phase == Phase.IDLE and not _dodging


func is_attacking() -> bool:
	return _phase != Phase.IDLE


func is_blocking() -> bool:
	return _blocking and _phase == Phase.IDLE


func is_dodging() -> bool:
	return _dodging


func try_light_attack() -> bool:
	if combat_config == null or _phase != Phase.IDLE or _dodging:
		return false
	if _combo_timer <= 0.0:
		_combo_index = 0
	_combo_index = mini(_combo_index + 1, combat_config.light_hit_count)
	_begin_attack(&"light", combat_config.light_active_start, combat_config.light_active_end, combat_config.recovery_light)
	light_hitbox.damage = combat_config.light_damage
	light_hitbox.knockback_x = combat_config.knockback_light * _facing
	_combo_timer = combat_config.combo_window_sec
	return true


func try_heavy_attack() -> bool:
	if combat_config == null or _phase != Phase.IDLE or _dodging or _blocking:
		return false
	_combo_index = 0
	_begin_attack(&"heavy", combat_config.heavy_windup, combat_config.heavy_active_end, combat_config.recovery_heavy)
	heavy_hitbox.damage = combat_config.heavy_damage
	heavy_hitbox.knockback_x = combat_config.knockback_heavy * _facing
	return true


func try_air_attack() -> bool:
	if combat_config == null or _phase != Phase.IDLE or _dodging or (_owner != null and _owner.is_on_floor()):
		return false
	_begin_attack(&"air", combat_config.air_active_start, combat_config.air_active_end, combat_config.recovery_light)
	air_hitbox.damage = combat_config.air_attack_damage
	air_hitbox.knockback_x = combat_config.knockback_light * _facing
	return true


func try_dodge() -> bool:
	if combat_config == null or _dodging or _phase != Phase.IDLE:
		return false
	_dodging = true
	_blocking = false
	_set_hurtbox_invulnerable(true)
	_current_kind = &"dodge"
	_phase = Phase.ACTIVE
	_phase_timer = combat_config.dodge_duration
	if _owner != null and _owner.has_method("begin_dodge"):
		_owner.call("begin_dodge", combat_config.dodge_duration)
	attack_started.emit(&"dodge")
	return true


func set_blocking(pressed: bool) -> void:
	if _phase != Phase.IDLE or _dodging:
		return
	_blocking = pressed
	if pressed:
		_counter_window = combat_config.counter_window_sec


func try_counter() -> bool:
	if combat_config == null or _counter_window <= 0.0 or not _blocking:
		return false
	_counter_window = 0.0
	_blocking = false
	EventBus.combat_countered.emit(_owner.global_position if _owner != null else Vector2.ZERO)
	_begin_attack(&"counter", 0.02, 0.12, combat_config.recovery_light)
	light_hitbox.damage = combat_config.counter_damage
	light_hitbox.knockback_x = combat_config.knockback_heavy * _facing
	return true


func apply_block_mitigation(amount: int) -> int:
	if not _blocking or combat_config == null:
		return amount
	EventBus.combat_blocked.emit(_owner.global_position if _owner != null else Vector2.ZERO)
	return int(ceil(float(amount) * (1.0 - combat_config.block_damage_reduction)))


func _begin_attack(kind: StringName, windup: float, active_end: float, recovery: float) -> void:
	_current_kind = kind
	_phase = Phase.WINDUP if windup > 0.0 else Phase.ACTIVE
	_phase_timer = windup if windup > 0.0 else active_end
	_attack_started_internal(kind, active_end, recovery)


func _attack_started_internal(kind: StringName, active_end: float, recovery: float) -> void:
	_active_end = active_end
	_recovery = recovery
	attack_started.emit(kind)


var _active_end: float = 0.0
var _recovery: float = 0.0


func _update_phase() -> void:
	if _phase_timer > 0.0:
		if _phase == Phase.ACTIVE:
			_align_hitbox(_current_kind)
		return
	match _phase:
		Phase.WINDUP:
			_phase = Phase.ACTIVE
			_phase_timer = _active_end
			_activate_hitbox(_current_kind)
		Phase.ACTIVE:
			_deactivate_all_hitboxes()
			if _current_kind == &"dodge":
				_finish_dodge()
				return
			_phase = Phase.RECOVERY
			_phase_timer = _recovery
		Phase.RECOVERY:
			_finish_attack()


func _finish_dodge() -> void:
	_dodging = false
	_phase = Phase.IDLE
	_current_kind = &""
	if combat_config != null:
		call_deferred("_clear_dodge_iframes", combat_config.dodge_i_frames)
	attack_finished.emit(&"dodge")


func _clear_dodge_iframes(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	_set_hurtbox_invulnerable(false)


func _finish_attack() -> void:
	var finished := _current_kind
	_phase = Phase.IDLE
	_current_kind = &""
	_deactivate_all_hitboxes()
	if finished != &"":
		if combat_config != null and CombatFeedback != null:
			CombatFeedback.request_camera_shake(combat_config.camera_shake_strength * 0.15, 0.08)
		attack_finished.emit(finished)


func _activate_hitbox(kind: StringName) -> void:
	_deactivate_all_hitboxes()
	var box: HitboxComponent = null
	match kind:
		&"light", &"counter":
			box = light_hitbox
		&"heavy":
			box = heavy_hitbox
		&"air":
			box = air_hitbox
	if box != null:
		box.team = &"player"
		box.set_active(true)
		_align_hitbox(kind)


func _align_hitbox(kind: StringName) -> void:
	var box: Area2D = null
	match kind:
		&"light", &"counter":
			box = light_hitbox
		&"heavy":
			box = heavy_hitbox
		&"air":
			box = air_hitbox
	if box == null:
		return
	box.position.x = absf(box.position.x) * _facing


func _deactivate_all_hitboxes() -> void:
	for node in [light_hitbox, heavy_hitbox, air_hitbox]:
		if node != null:
			node.set_active(false)


func _set_hurtbox_invulnerable(value: bool) -> void:
	var hurt := get_parent().get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt != null:
		hurt.set_invulnerable(value)
		if _owner != null and _owner.has_method("set_hurt_invulnerable"):
			_owner.call("set_hurt_invulnerable", value)