class_name AliaMarker
extends CharacterBody2D

## Controlador de ALIA V0.1.1: movimiento avanzado, dash, combate v1 y respawn.
## La presentación visual vive en AliaPresentation, no en este controlador.

enum MoveState { GROUND, AIR, DASH, HURT, DEAD }

@export var movement_config: PlayerMovementConfig
@export var respawn_position: Vector2 = Vector2(80, 304)

@onready var marker_label: Label = $MarkerLabel
@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var health: HealthComponent = $HealthComponent
@onready var damageable: Damageable = $Damageable
@onready var combat: AliaCombat = $AliaCombat

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _air_jumps_left: int = 0
var _facing: float = 1.0
var _move_state: MoveState = MoveState.GROUND
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _hurt_timer: float = 0.0
var _jump_held: bool = false
var _knockback_velocity: Vector2 = Vector2.ZERO
var _respawn_pos: Vector2


func _ready() -> void:
	add_to_group("alia_marker")
	add_to_group("player")
	if movement_config == null:
		movement_config = load("res://data/player/alia_movement_default.tres") as PlayerMovementConfig
	_respawn_pos = respawn_position
	floor_max_angle = deg_to_rad(46.0)
	if movement_config != null:
		floor_snap_length = movement_config.floor_snap_pixels
		_air_jumps_left = movement_config.max_air_jumps
	if marker_label != null:
		marker_label.text = LocalizationService.t("alia.marker")
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if get_node_or_null("AliaPresentation") != null:
			sprite.visible = false
	if hurtbox != null:
		hurtbox.team = &"player"
		hurtbox.invulnerable = false
	if health != null:
		health.enabled = true
		health.depleted.connect(_on_health_depleted)
		_sync_health_from_save()
	if damageable != null:
		damageable.damaged.connect(_on_damaged)
	EventBus.player_respawn_requested.connect(_on_respawn_requested)
	call_deferred("_apply_save_spawn")


func _physics_process(delta: float) -> void:
	if _move_state == MoveState.DEAD:
		return
	if CombatFeedback != null and CombatFeedback.is_hitstop_active():
		return
	_dash_cooldown_timer = maxf(_dash_cooldown_timer - delta, 0.0)
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		if _hurt_timer <= 0.0 and _move_state == MoveState.HURT:
			_move_state = MoveState.AIR if not is_on_floor() else MoveState.GROUND
	var was_on_floor := is_on_floor()
	if was_on_floor:
		_coyote_timer = movement_config.coyote_time if movement_config != null else 0.12
		_air_jumps_left = movement_config.max_air_jumps if movement_config != null else 1
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = movement_config.jump_buffer_time if movement_config != null else 0.1
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)
	if Input.is_action_just_released("jump"):
		_jump_held = false
	elif Input.is_action_pressed("jump"):
		_jump_held = true

	_process_combat_input()
	if _move_state == MoveState.DASH:
		_process_dash(delta)
	else:
		_process_gravity(delta)
		_process_horizontal(delta)
		_try_jump()
	if _knockback_velocity.length_squared() > 4.0:
		velocity += _knockback_velocity
		_knockback_velocity = _knockback_velocity.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	move_and_slide()
	_resolve_one_way_platforms()
	_update_facing_sprite()
	_update_move_state(was_on_floor)


func _process_combat_input() -> void:
	if combat == null:
		return
	if Input.is_action_just_pressed("dash") and _dash_cooldown_timer <= 0.0 and _move_state != MoveState.HURT:
		if combat.try_dodge() or _try_dash():
			return
	if Input.is_action_pressed("block"):
		combat.set_blocking(true)
		if Input.is_action_just_pressed("attack_light") and combat.try_counter():
			velocity.x *= 0.25
			return
	else:
		combat.set_blocking(false)
	if combat.is_attacking() or combat.is_dodging():
		return
	if Input.is_action_just_pressed("attack_heavy"):
		combat.try_heavy_attack()
	elif Input.is_action_just_pressed("attack_light"):
		if not is_on_floor():
			combat.try_air_attack()
		else:
			combat.try_light_attack()


func _process_gravity(delta: float) -> void:
	var g := movement_config.gravity if movement_config != null else 640.0
	var max_fall := movement_config.max_fall_speed if movement_config != null else 520.0
	if not is_on_floor():
		velocity.y += g * delta
		velocity.y = minf(velocity.y, max_fall)
	elif velocity.y > 0.0:
		velocity.y = 0.0
	if not _jump_held and velocity.y < 0.0 and _move_state != MoveState.DASH:
		var cut := movement_config.jump_cut_multiplier if movement_config != null else 0.42
		velocity.y *= cut


func _process_horizontal(delta: float) -> void:
	if combat != null and (combat.is_attacking() or combat.is_blocking()):
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		return
	var direction: float = Input.get_axis("move_left", "move_right")
	var on_floor := is_on_floor()
	var cfg := movement_config
	var target_speed := (cfg.move_speed if cfg != null else 90.0) * direction
	var accel := cfg.ground_accel if on_floor else cfg.air_accel * cfg.air_control_multiplier if cfg != null else 900.0
	var decel := cfg.ground_decel if on_floor else cfg.air_decel if cfg != null else 900.0
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, target_speed, accel * delta)
		_facing = signf(direction)
	elif absf(velocity.x) > 0.1:
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	else:
		velocity.x = 0.0


func _try_jump() -> void:
	if movement_config == null:
		return
	var can_ground_jump := _coyote_timer > 0.0
	var can_air_jump := not is_on_floor() and _air_jumps_left > 0
	if _jump_buffer_timer > 0.0 and (can_ground_jump or can_air_jump):
		velocity.y = movement_config.jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		if not can_ground_jump and can_air_jump:
			_air_jumps_left -= 1
		_jump_held = true


func _try_dash() -> bool:
	if movement_config == null or _dash_cooldown_timer > 0.0:
		return false
	_dash_timer = movement_config.dash_duration
	_dash_cooldown_timer = movement_config.dash_cooldown
	_move_state = MoveState.DASH
	velocity = Vector2(_facing * movement_config.dash_speed, 0.0)
	return true


func begin_dodge(duration: float) -> void:
	_move_state = MoveState.DASH
	_dash_timer = duration
	velocity = Vector2(_facing * (movement_config.dash_speed * 0.85 if movement_config != null else 220.0), 0.0)


func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	if _dash_timer <= 0.0:
		_move_state = MoveState.AIR if not is_on_floor() else MoveState.GROUND
		velocity.x *= 0.5


func get_facing_sign() -> float:
	return _facing


func get_horizontal_speed() -> float:
	return velocity.x


func get_move_state_name() -> String:
	return MoveState.keys()[_move_state]


func set_hurt_invulnerable(value: bool) -> void:
	if hurtbox != null:
		hurtbox.set_invulnerable(value)


func _update_facing_sprite() -> void:
	if sprite != null and _facing != 0.0:
		sprite.flip_h = _facing < 0.0


func _update_move_state(was_on_floor: bool) -> void:
	if _move_state == MoveState.DASH or _move_state == MoveState.HURT or _move_state == MoveState.DEAD:
		return
	_move_state = MoveState.GROUND if is_on_floor() else MoveState.AIR
	if was_on_floor != is_on_floor() and is_on_floor():
		_air_jumps_left = movement_config.max_air_jumps if movement_config != null else 1


func modify_incoming_damage(amount: int, _hitbox: HitboxComponent) -> int:
	if combat != null:
		return combat.apply_block_mitigation(amount)
	return amount


func apply_knockback_from_hit(hitbox: HitboxComponent) -> void:
	if hitbox == null:
		return
	_knockback_velocity = Vector2(hitbox.knockback_x, -40.0)


func _on_damaged(amount: int, _team: StringName) -> void:
	if amount <= 0:
		return
	_hurt_timer = 0.22
	_move_state = MoveState.HURT
	_knockback_velocity = Vector2(-_facing * 80.0, -60.0)
	EventBus.player_damaged.emit(amount, health.current_health if health != null else 0)
	_persist_health()


func _on_health_depleted() -> void:
	_move_state = MoveState.DEAD
	velocity = Vector2.ZERO
	EventBus.player_died.emit()
	call_deferred("_respawn_after_death")


func _respawn_after_death() -> void:
	await get_tree().create_timer(0.8).timeout
	_respawn_at(_respawn_pos)


func _respawn_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_move_state = MoveState.GROUND
	if health != null:
		health.reset_health()
	_persist_health()
	EventBus.player_respawned.emit()


func _on_respawn_requested(pos: Vector2) -> void:
	_respawn_pos = pos
	_respawn_at(pos)


func _apply_save_spawn() -> void:
	var save := SaveManager.read_save(0)
	if save.player_current_health > 0 and health != null:
		health.current_health = mini(save.player_current_health, health.max_health)


func _sync_health_from_save() -> void:
	var save := SaveManager.read_save(0)
	if save.last_respawn_x != 0.0 or save.last_respawn_y != 0.0:
		_respawn_pos = Vector2(save.last_respawn_x, save.last_respawn_y)
	if health == null:
		return
	if save.player_max_health > 0:
		health.max_health = save.player_max_health
	if save.player_current_health > 0:
		health.current_health = mini(save.player_current_health, health.max_health)
	else:
		health.reset_health()
	health.health_changed.emit(health.current_health, health.max_health)


func _persist_health() -> void:
	if health == null:
		return
	var save := SaveManager.read_save(0)
	save.player_current_health = health.current_health
	save.player_max_health = health.max_health
	save.last_respawn_x = _respawn_pos.x
	save.last_respawn_y = _respawn_pos.y
	SaveManager.write_save(save)


func _resolve_one_way_platforms() -> void:
	if velocity.y >= 0.0:
		return
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision == null:
			continue
		var normal := collision.get_normal()
		if normal.y < -0.5:
			position += collision.get_remainder()
			velocity.y = 0.0