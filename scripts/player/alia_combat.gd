class_name AliaCombat
extends Node2D

## Combate V0.1.2: combo de 3, pesado, aéreo, descendente, dash ofensivo, parry, ejecución.

signal attack_started(kind: StringName)
signal attack_finished(kind: StringName)
signal combo_updated(index: int)

enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

@export var combat_config: CombatConfig
@export var owner_body_path: NodePath

@onready var light_hitbox: HitboxComponent = $AttackHitboxes/LightHitbox
@onready var heavy_hitbox: HitboxComponent = $AttackHitboxes/HeavyHitbox
@onready var air_hitbox: HitboxComponent = $AttackHitboxes/AirHitbox
@onready var down_hitbox: HitboxComponent = $AttackHitboxes/DownHitbox
@onready var dash_hitbox: HitboxComponent = $AttackHitboxes/DashHitbox
@onready var execute_hitbox: HitboxComponent = $AttackHitboxes/ExecuteHitbox

var _owner: CharacterBody2D
var _phase: Phase = Phase.IDLE
var _phase_timer: float = 0.0
var _current_kind: StringName = &""
var _combo_index: int = 0
var _combo_timer: float = 0.0
var _blocking: bool = false
var _dodging: bool = false
var _parry_window: float = 0.0
var _counter_window: float = 0.0
var _parry_success: bool = false
var _facing: float = 1.0
var _buffer_kind: StringName = &""
var _buffer_timer: float = 0.0
var _last_light_press: float = -10.0
var _clock: float = 0.0
var _mash_penalty: bool = false
var _recovery_elapsed: float = 0.0
var _windup: float = 0.0
var _active_end: float = 0.0
var _active_elapsed: float = 0.0
var _recovery: float = 0.0
var _hit_connected: bool = false
var _blade_light_x: float = 23.0
var _blade_light_size: Vector2 = Vector2(38, 26)


func _ready() -> void:
	if combat_config == null:
		combat_config = load("res://data/player/alia_combat_default.tres") as CombatConfig
	_store_blade_reach()
	if AliaLoadout != null and not AliaLoadout.weapon_changed.is_connected(_on_weapon_changed):
		AliaLoadout.weapon_changed.connect(_on_weapon_changed)
		_apply_weapon_reach()
	if owner_body_path != NodePath():
		_owner = get_node_or_null(owner_body_path) as CharacterBody2D
	if _owner == null:
		_owner = get_parent() as CharacterBody2D
	_deactivate_all_hitboxes()
	_unique_heavy_shape()
	_connect_hitboxes()


func _physics_process(delta: float) -> void:
	_clock += delta
	# La ventana de combo se descuenta solo cuando el golpe en curso ha terminado.
	if not (_current_kind == &"light" and _phase != Phase.IDLE):
		_combo_timer = maxf(_combo_timer - delta, 0.0)
	_counter_window = maxf(_counter_window - delta, 0.0)
	_parry_window = maxf(_parry_window - delta, 0.0)
	if not _holds_combo_buffer():
		_buffer_timer = maxf(_buffer_timer - delta, 0.0)
	if _buffer_timer <= 0.0:
		_buffer_kind = &""
	if _phase != Phase.IDLE:
		_phase_timer -= delta
		if _phase == Phase.RECOVERY:
			_recovery_elapsed += delta
		_update_phase()
	if _owner != null and _owner.has_method("get_facing_sign"):
		_facing = float(_owner.call("get_facing_sign"))
	_try_consume_buffer()


func can_accept_movement_input() -> bool:
	return _phase == Phase.IDLE and not _dodging


func is_attacking() -> bool:
	return _phase != Phase.IDLE and _current_kind != &"dodge"


func is_blocking() -> bool:
	return _blocking and _phase == Phase.IDLE


func is_dodging() -> bool:
	return _dodging


func is_parrying() -> bool:
	return _parry_window > 0.0 and _blocking


func get_combo_index() -> int:
	return _combo_index


func get_attack_kind() -> StringName:
	return _current_kind


func get_phase_name() -> String:
	return Phase.keys()[_phase]


func heavy_arc_progress() -> float:
	if _current_kind != &"heavy":
		return 0.0
	if _phase == Phase.WINDUP:
		return 0.0
	if _phase == Phase.ACTIVE:
		var duration := maxf(_active_end, 0.001)
		return clampf(_active_elapsed / duration, 0.0, 1.0)
	if _phase == Phase.RECOVERY:
		return 1.0
	return 0.0


## Avance de 0 a 1 dentro de la fase actual. Solo lectura para la presentación.
func phase_progress() -> float:
	match _phase:
		Phase.WINDUP:
			return clampf(1.0 - _phase_timer / maxf(_windup, 0.001), 0.0, 1.0)
		Phase.ACTIVE:
			return clampf(_active_elapsed / maxf(_active_end, 0.001), 0.0, 1.0)
		Phase.RECOVERY:
			return clampf(_recovery_elapsed / maxf(_recovery, 0.001), 0.0, 1.0)
	return 0.0


func buffer_action(kind: StringName) -> void:
	if combat_config == null:
		return
	_buffer_kind = kind
	_buffer_timer = combat_config.input_buffer_sec


func try_light_attack() -> bool:
	if combat_config == null or _dodging:
		return false
	if not AbilityUnlock.is_unlocked("light_attack"):
		return false
	if _phase != Phase.IDLE:
		if _can_cancel_into_combo():
			pass
		else:
			buffer_action(&"light")
			return false
	var now := _clock
	_mash_penalty = (now - _last_light_press) < combat_config.mash_interval_sec
	_last_light_press = now
	if _combo_timer <= 0.0 or _combo_index >= combat_config.light_hit_count:
		_combo_index = 0
	_combo_index = mini(_combo_index + 1, combat_config.light_hit_count)
	var start := combat_config.light_active_start
	var ending := combat_config.light_active_end
	var recovery := combat_config.recovery_light_combo
	if _combo_index == 2:
		start = combat_config.light2_active_start
		ending = combat_config.light2_active_end
	elif _combo_index >= 3:
		start = combat_config.light3_active_start
		ending = combat_config.light3_active_end
		recovery = combat_config.recovery_light_3
	_begin_attack(&"light", start, ending, recovery * _recovery_scale())
	var dmg := combat_config.light_damage
	if _combo_index == 2:
		dmg = combat_config.light_damage_2
	elif _combo_index >= 3:
		dmg = combat_config.light_damage_3
	if _mash_penalty:
		dmg = maxi(1, int(round(float(dmg) * combat_config.mash_damage_scale)))
	light_hitbox.damage = _scaled_damage(dmg)
	var push: float = combat_config.knockback_light if _combo_index >= combat_config.light_hit_count else combat_config.knockback_light_chain
	light_hitbox.knockback_x = push * _facing
	light_hitbox.stun_sec = combat_config.stun_light_sec
	light_hitbox.hitstop_sec = combat_config.hitstop_sec
	light_hitbox.attack_kind = &"light"
	_combo_timer = combat_config.combo_window_sec
	combo_updated.emit(_combo_index)
	EventBus.combo_changed.emit(_combo_index)
	return true


func try_heavy_attack() -> bool:
	if combat_config == null or _dodging or _blocking:
		return false
	if not AbilityUnlock.is_unlocked("heavy_attack"):
		return false
	if _phase != Phase.IDLE:
		buffer_action(&"heavy")
		return false
	if not _spend(combat_config.cost_heavy):
		return false
	_combo_index = 0
	var heavy_active := combat_config.heavy_active_end
	if heavy_active > 0.28:
		heavy_active = 0.24
	_begin_attack(&"heavy", combat_config.heavy_windup, heavy_active, combat_config.recovery_heavy * _recovery_scale())
	heavy_hitbox.damage = _scaled_damage(combat_config.heavy_damage)
	heavy_hitbox.knockback_x = combat_config.knockback_heavy * _facing
	heavy_hitbox.stun_sec = combat_config.stun_heavy_sec
	heavy_hitbox.hitstop_sec = combat_config.hitstop_heavy_sec
	heavy_hitbox.attack_kind = &"heavy"
	return true


func try_air_attack() -> bool:
	if combat_config == null or _dodging:
		return false
	if not AbilityUnlock.is_unlocked("air_attack"):
		return false
	if _owner != null and _owner.is_on_floor():
		return false
	if _phase != Phase.IDLE:
		buffer_action(&"air")
		return false
	_begin_attack(&"air", combat_config.air_active_start, combat_config.air_active_end, combat_config.recovery_light)
	air_hitbox.damage = combat_config.air_attack_damage
	air_hitbox.knockback_x = combat_config.knockback_light * _facing
	air_hitbox.stun_sec = combat_config.stun_light_sec
	air_hitbox.attack_kind = &"air"
	return true


func try_down_attack() -> bool:
	if combat_config == null or _dodging:
		return false
	if not AbilityUnlock.is_unlocked("down_attack"):
		return false
	if _owner != null and _owner.is_on_floor():
		return false
	if _phase != Phase.IDLE:
		buffer_action(&"down")
		return false
	if not _spend(combat_config.cost_down):
		return false
	_begin_attack(&"down", combat_config.down_active_start, combat_config.down_active_end, combat_config.recovery_down)
	down_hitbox.damage = combat_config.down_attack_damage
	down_hitbox.knockback_x = 0.0
	down_hitbox.knockback_y = combat_config.knockback_down
	down_hitbox.stun_sec = combat_config.stun_heavy_sec
	down_hitbox.attack_kind = &"down"
	if _owner != null:
		_owner.velocity.y = maxf(_owner.velocity.y, 280.0)
	return true


func try_dash_attack() -> bool:
	if combat_config == null or _dodging:
		return false
	if not AbilityUnlock.is_unlocked("dash_attack"):
		return false
	if _phase != Phase.IDLE:
		return false
	if not _spend(combat_config.cost_dash_attack):
		return false
	_begin_attack(&"dash_attack", combat_config.dash_attack_start, combat_config.dash_attack_end, combat_config.recovery_light)
	dash_hitbox.damage = combat_config.dash_attack_damage
	dash_hitbox.knockback_x = combat_config.knockback_light * _facing
	dash_hitbox.stun_sec = combat_config.stun_light_sec
	dash_hitbox.attack_kind = &"dash_attack"
	if _owner != null and _owner.has_method("begin_dodge"):
		_owner.call("begin_dodge", combat_config.dodge_duration)
	return true


func try_execute() -> bool:
	if combat_config == null or _dodging or _blocking:
		return false
	if not AbilityUnlock.is_unlocked("execute"):
		return false
	if _phase != Phase.IDLE:
		buffer_action(&"execute")
		return false
	var target := _find_executable()
	if target == null:
		return false
	if not _spend(combat_config.cost_execute):
		return false
	_begin_attack(&"execute", combat_config.execute_windup, combat_config.execute_active_end, combat_config.recovery_execute)
	execute_hitbox.damage = combat_config.execute_damage
	execute_hitbox.knockback_x = combat_config.knockback_heavy * _facing
	execute_hitbox.stun_sec = 0.4
	execute_hitbox.attack_kind = &"execute"
	if target.has_method("receive_execute"):
		target.call("receive_execute", combat_config.execute_damage)
	EventBus.combat_executed.emit(target.global_position)
	return true


func try_dodge() -> bool:
	if combat_config == null or _dodging:
		return false
	if not AbilityUnlock.is_unlocked("dash"):
		return false
	if _phase != Phase.IDLE and not _can_cancel_into_dash():
		return false
	_interrupt_attack()
	_dodging = true
	_blocking = false
	_parry_window = 0.0
	_set_hurtbox_invulnerable(true)
	_current_kind = &"dodge"
	_phase = Phase.ACTIVE
	_phase_timer = combat_config.dodge_duration
	if _owner != null and _owner.has_method("begin_dodge"):
		_owner.call("begin_dodge", combat_config.dodge_duration)
	attack_started.emit(&"dodge")
	return true


func set_blocking(pressed: bool) -> void:
	if _dodging:
		return
	if _phase != Phase.IDLE:
		return
	if pressed and not _blocking:
		_parry_window = combat_config.parry_window_sec if combat_config != null else 0.12
		_parry_success = false
	if not pressed:
		_parry_window = 0.0
	_blocking = pressed


func try_counter() -> bool:
	if combat_config == null or _counter_window <= 0.0:
		return false
	if not AbilityUnlock.is_unlocked("counter"):
		return false
	if not _parry_success:
		return false
	_counter_window = 0.0
	_blocking = false
	_parry_success = false
	EventBus.combat_countered.emit(_owner.global_position if _owner != null else Vector2.ZERO)
	_begin_attack(&"counter", 0.02, 0.12, combat_config.recovery_light)
	light_hitbox.damage = combat_config.counter_damage
	light_hitbox.knockback_x = combat_config.knockback_heavy * _facing
	light_hitbox.stun_sec = combat_config.stun_heavy_sec
	light_hitbox.attack_kind = &"counter"
	return true


func apply_block_mitigation(amount: int) -> int:
	if combat_config == null:
		return amount
	var pos := _owner.global_position if _owner != null else Vector2.ZERO
	if _blocking and _parry_window > 0.0 and AbilityUnlock.is_unlocked("parry"):
		_parry_window = 0.0
		_parry_success = true
		_counter_window = combat_config.counter_window_sec
		EventBus.combat_parried.emit(pos)
		return 0
	if not _blocking:
		return amount
	EventBus.combat_blocked.emit(pos)
	return int(ceil(float(amount) * (1.0 - combat_config.block_damage_reduction)))


func on_perfect_defense(_hitbox: HitboxComponent) -> void:
	pass


func reset_combat() -> void:
	_interrupt_attack()
	_dodging = false
	_blocking = false
	_parry_window = 0.0
	_counter_window = 0.0
	_parry_success = false
	_combo_index = 0
	_combo_timer = 0.0
	_buffer_kind = &""
	_buffer_timer = 0.0
	_phase = Phase.IDLE
	_current_kind = &""
	_set_hurtbox_invulnerable(false)
	_deactivate_all_hitboxes()


func debug_snapshot() -> Dictionary:
	return {
		"phase": get_phase_name(),
		"kind": str(_current_kind),
		"combo": _combo_index,
		"blocking": _blocking,
		"parry": is_parrying(),
		"counter": _counter_window,
		"buffer": str(_buffer_kind),
		"mash": _mash_penalty,
	}


func _spend(amount: float) -> bool:
	if _owner == null:
		return true
	var energy := _owner.get_node_or_null("CelestialEnergy") as CelestialEnergy
	if energy == null:
		return true
	return energy.try_spend(amount)


func _can_cancel_into_combo() -> bool:
	if combat_config == null:
		return false
	if _current_kind != &"light":
		return false
	if _phase != Phase.RECOVERY:
		return false
	return _recovery_elapsed >= combat_config.combo_chain_delay_sec and _combo_index < combat_config.light_hit_count


## Una pulsación durante los golpes 1 y 2 se guarda hasta que se abre el encadenado.
func _holds_combo_buffer() -> bool:
	return combat_config != null and _buffer_kind == &"light" and _buffer_timer > 0.0 \
		and _current_kind == &"light" and _phase != Phase.IDLE \
		and _combo_index < combat_config.light_hit_count


func _can_cancel_into_dash() -> bool:
	if combat_config == null:
		return false
	return _phase == Phase.RECOVERY and _recovery_elapsed >= combat_config.cancel_window_start


func _interrupt_attack() -> void:
	if _phase == Phase.IDLE:
		return
	_deactivate_all_hitboxes()
	_reset_heavy_hitbox()
	_phase = Phase.IDLE
	_current_kind = &""


func _try_consume_buffer() -> void:
	if _buffer_kind == &"" or _phase != Phase.IDLE:
		if _buffer_kind == &"light" and _can_cancel_into_combo():
			_buffer_kind = &""
			try_light_attack()
		return
	var kind := _buffer_kind
	_buffer_kind = &""
	_buffer_timer = 0.0
	match kind:
		&"light":
			if _owner != null and not _owner.is_on_floor():
				try_air_attack()
			else:
				try_light_attack()
		&"heavy":
			try_heavy_attack()
		&"air":
			try_air_attack()
		&"down":
			try_down_attack()
		&"execute":
			try_execute()


func _begin_attack(kind: StringName, windup: float, active_end: float, recovery: float) -> void:
	_current_kind = kind
	_hit_connected = false
	_recovery_elapsed = 0.0
	_active_elapsed = 0.0
	_phase = Phase.WINDUP if windup > 0.0 else Phase.ACTIVE
	_phase_timer = windup if windup > 0.0 else active_end
	_windup = windup
	_active_end = active_end
	_recovery = recovery
	if _phase == Phase.ACTIVE:
		_activate_hitbox(kind)
	attack_started.emit(kind)


func _update_phase() -> void:
	if _phase_timer > 0.0:
		if _phase == Phase.ACTIVE:
			_active_elapsed += get_physics_process_delta_time()
			_align_hitbox(_current_kind)
		return
	match _phase:
		Phase.WINDUP:
			_phase = Phase.ACTIVE
			_phase_timer = _active_end
			_active_elapsed = 0.0
			_activate_hitbox(_current_kind)
		Phase.ACTIVE:
			_deactivate_all_hitboxes()
			if _current_kind == &"dodge":
				_finish_dodge()
				return
			if _current_kind == &"down":
				EventBus.combat_down_slam.emit(_owner.global_position if _owner != null else Vector2.ZERO)
			_phase = Phase.RECOVERY
			_phase_timer = _recovery
			_recovery_elapsed = 0.0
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
	if not _dodging:
		_set_hurtbox_invulnerable(false)


func _finish_attack() -> void:
	var finished := _current_kind
	if finished == &"light" and combat_config != null and _combo_index >= combat_config.light_hit_count:
		_combo_timer = 0.0
	_phase = Phase.IDLE
	_current_kind = &""
	_deactivate_all_hitboxes()
	_reset_heavy_hitbox()
	if finished != &"":
		if _hit_connected and combat_config != null and CombatFeedback != null:
			CombatFeedback.request_camera_shake(combat_config.camera_shake_strength * 0.15, 0.08)
		attack_finished.emit(finished)


func _activate_hitbox(kind: StringName) -> void:
	_deactivate_all_hitboxes()
	var box := _hitbox_for(kind)
	if box != null:
		box.team = &"player"
		box.set_active(true)
		_align_hitbox(kind)


func _align_hitbox(kind: StringName) -> void:
	var box := _hitbox_for(kind)
	if box == null:
		return
	if kind == &"down":
		box.position.x = 0.0
		return
	box.position.x = absf(box.position.x) * _facing
	if kind == &"heavy":
		var progress := heavy_arc_progress()
		# Tajo ascendente: bajo, medio y alto delante de ALIA. El origen está en los pies.
		box.position.y = lerpf(-8.0, -40.0, progress)
		box.position.x = (18.0 + progress * 6.0) * _facing
		var shape_node := box.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var rect := shape_node.shape as RectangleShape2D
			rect.size = Vector2(26.0, 22.0 + progress * 8.0)


func _hitbox_for(kind: StringName) -> HitboxComponent:
	match kind:
		&"light", &"counter":
			return light_hitbox
		&"heavy":
			return heavy_hitbox
		&"air":
			return air_hitbox
		&"down":
			return down_hitbox
		&"dash_attack":
			return dash_hitbox
		&"execute":
			return execute_hitbox
		_:
			return null


func _unique_heavy_shape() -> void:
	if heavy_hitbox == null:
		return
	var shape_node := heavy_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape != null:
		shape_node.shape = shape_node.shape.duplicate()


func _reset_heavy_hitbox() -> void:
	if heavy_hitbox == null:
		return
	heavy_hitbox.position = Vector2(16.0 * _facing, -12.0)
	var shape_node := heavy_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is RectangleShape2D:
		(shape_node.shape as RectangleShape2D).size = Vector2(24.0, 18.0)


func _deactivate_all_hitboxes() -> void:
	for node in [light_hitbox, heavy_hitbox, air_hitbox, down_hitbox, dash_hitbox, execute_hitbox]:
		if node != null:
			node.set_active(false)


func _set_hurtbox_invulnerable(value: bool) -> void:
	var hurt := get_parent().get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt != null:
		hurt.set_invulnerable(value)
		if _owner != null and _owner.has_method("set_hurt_invulnerable"):
			_owner.call("set_hurt_invulnerable", value)


func _connect_hitboxes() -> void:
	for node in [light_hitbox, heavy_hitbox, air_hitbox, down_hitbox, dash_hitbox, execute_hitbox]:
		if node != null and not node.hit_hurtbox.is_connected(_on_hitbox_connected):
			node.hit_hurtbox.connect(_on_hitbox_connected)


func _on_hitbox_connected(_hurtbox: HurtboxComponent) -> void:
	_hit_connected = true
	if _current_kind == &"heavy" and combat_config != null and CombatFeedback != null:
		CombatFeedback.request_camera_shake(combat_config.camera_shake_strength * combat_config.heavy_impact_shake_scale, 0.14)
	if not _mash_penalty and combat_config != null and _owner != null:
		var energy := _owner.get_node_or_null("CelestialEnergy") as CelestialEnergy
		if energy != null:
			energy.add_energy(0.0)


func _find_executable() -> Node2D:
	if _owner == null or combat_config == null:
		return null
	var best: Node2D = null
	var best_dist := combat_config.execute_reach
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy == null:
			continue
		if enemy.has_method("is_executable") and not bool(enemy.call("is_executable")):
			continue
		var dist := _owner.global_position.distance_to(enemy.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = enemy
	return best


func _scaled_damage(base: int) -> int:
	var scale := AliaLoadout.damage_scale() if AliaLoadout != null else 1.0
	return maxi(1, int(round(float(base) * scale)))


func _recovery_scale() -> float:
	return AliaLoadout.recovery_scale() if AliaLoadout != null else 1.0


func _store_blade_reach() -> void:
	if light_hitbox == null:
		return
	_blade_light_x = absf(light_hitbox.position.x)
	var shape_node := light_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is RectangleShape2D:
		shape_node.shape = (shape_node.shape as RectangleShape2D).duplicate()
		_blade_light_size = (shape_node.shape as RectangleShape2D).size


func _on_weapon_changed(_weapon_id: String) -> void:
	_apply_weapon_reach()


func _apply_weapon_reach() -> void:
	if light_hitbox == null:
		return
	var reach := AliaLoadout.reach_scale() if AliaLoadout != null else 1.0
	light_hitbox.position.x = _blade_light_x * reach * (1.0 if light_hitbox.position.x >= 0.0 else -1.0)
	var shape_node := light_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is RectangleShape2D:
		(shape_node.shape as RectangleShape2D).size = Vector2(_blade_light_size.x * reach, _blade_light_size.y)
