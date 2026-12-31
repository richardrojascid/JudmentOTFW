class_name AliaMarker
extends CharacterBody2D

## Controlador de ALIA V0.1.2: movimiento, planeo, dash aéreo, combate evolucionado y respawn.
## La presentación visual vive en AliaPresentation, no en este controlador.

enum MoveState { GROUND, AIR, DASH, GLIDE, LAND, HURT, DEAD }

## Señales de locomoción para la presentación. No alteran la física.
signal jumped(is_double: bool)
signal landed(fall_speed: float)
signal turned(direction: float)
signal dash_started(direction: float)
signal dash_ended
signal locomotion_reset

@export var movement_config: PlayerMovementConfig
@export var respawn_position: Vector2 = Vector2(80, 304)

@onready var marker_label: Label = $MarkerLabel
@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var health: HealthComponent = $HealthComponent
@onready var damageable: Damageable = $Damageable
@onready var combat: AliaCombat = $AliaCombat
@onready var energy: CelestialEnergy = $CelestialEnergy
@onready var transformation: AliaTransformation = $AliaTransformation

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _air_jumps_left: int = 0
var _air_dashes_left: int = 0
var _facing: float = 1.0
var _move_state: MoveState = MoveState.GROUND
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _hurt_timer: float = 0.0
var _hurt_iframes: float = 0.0
var _jump_held: bool = false
var _jump_cut_applied: bool = false
var _used_double_jump: bool = false
var _glide_timer: float = 0.0
var _land_timer: float = 0.0
var _idle_timer: float = 0.0
var _knockback_velocity: Vector2 = Vector2.ZERO
var reaction: AliaHitReaction = AliaHitReaction.new()
var _blocked_hit: bool = false
var _respawn_pos: Vector2
var _last_fall_speed: float = 0.0
var _dash_is_air: bool = false
var _dash_total: float = 0.0
var _dash_base_speed: float = 0.0
var _move_input: float = 0.0
## Entrada horizontal opcional para pruebas y demostraciones del laboratorio.
var scripted_input_enabled: bool = false
var scripted_axis: float = 0.0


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
		_air_dashes_left = movement_config.air_dashes_per_airtime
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
	_ensure_judgment_visual()
	_ensure_abyss_flame()
	call_deferred("_apply_save_spawn")


func _ensure_abyss_flame() -> void:
	if get_node_or_null("AbyssFlame") != null:
		return
	var flame := AbyssFlame.new()
	flame.name = "AbyssFlame"
	add_child(flame)


func _physics_process(delta: float) -> void:
	if _move_state == MoveState.DEAD:
		return
	if CombatFeedback != null and CombatFeedback.is_hitstop_active():
		# Una pulsación de J durante la congelación del impacto no se pierde.
		if Input.is_action_just_pressed("attack_light") and combat != null and combat.get_attack_kind() == &"light":
			combat.buffer_action(&"light")
		return
	_dash_cooldown_timer = maxf(_dash_cooldown_timer - delta, 0.0)
	_land_timer = maxf(_land_timer - delta, 0.0)
	_hurt_iframes = maxf(_hurt_iframes - delta, 0.0)
	if _hurt_iframes <= 0.0 and hurtbox != null and _move_state != MoveState.DASH:
		if combat == null or not combat.is_dodging():
			hurtbox.set_invulnerable(false)
	reaction.tick_cooldown(delta)
	if _hurt_iframes > 0.0 and hurtbox != null:
		hurtbox.set_invulnerable(true)
	if reaction.is_active() and _process_reaction(delta):
		return
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		if _hurt_timer <= 0.0 and _move_state == MoveState.HURT:
			_move_state = MoveState.AIR if not is_on_floor() else MoveState.GROUND
	var was_on_floor := is_on_floor()
	if was_on_floor:
		_coyote_timer = movement_config.coyote_time if movement_config != null else 0.12
		_air_jumps_left = movement_config.max_air_jumps if movement_config != null else 1
		_air_dashes_left = movement_config.air_dashes_per_airtime if movement_config != null else 1
		_used_double_jump = false
		_glide_timer = 0.0
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
		_last_fall_speed = velocity.y

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = movement_config.jump_buffer_time if movement_config != null else 0.1
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)
	if Input.is_action_just_released("jump"):
		_jump_held = false
	elif Input.is_action_pressed("jump"):
		_jump_held = true

	_process_combat_input()
	# Salto y planeo comparten tecla: el coyote time tiene prioridad sobre planear.
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not is_on_floor() and (_move_state == MoveState.GLIDE or _move_state == MoveState.AIR or _move_state == MoveState.GROUND or _move_state == MoveState.LAND):
		_try_jump()
		if velocity.y < 0.0 and _move_state == MoveState.GLIDE:
			_move_state = MoveState.AIR
	if _move_state == MoveState.DASH:
		_process_dash(delta)
	elif _move_state == MoveState.GLIDE:
		_process_glide(delta)
		_process_horizontal(delta)
		if not _wants_glide():
			_move_state = MoveState.AIR
	else:
		_try_start_glide()
		_process_gravity(delta)
		_process_horizontal(delta)
		_try_jump()
	if _knockback_velocity.length_squared() > 4.0:
		# El empuje sustituye a la velocidad horizontal; sumarlo cada cuadro lo acumulaba.
		velocity.x = _knockback_velocity.x
		_knockback_velocity = _knockback_velocity.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	move_and_slide()
	_resolve_one_way_platforms()
	_recover_if_outside_map()
	_update_facing_sprite()
	_update_move_state(was_on_floor)
	_update_idle_timer(delta)


func _process_reaction(delta: float) -> bool:
	var was_down: bool = reaction.is_knockdown()
	var g: float = movement_config.gravity if movement_config != null else 640.0
	var max_fall: float = movement_config.max_fall_speed if movement_config != null else 520.0
	_move_input = 0.0
	_jump_buffer_timer = 0.0
	_idle_timer = 0.0
	if not reaction.tick(self, delta, g, max_fall):
		_hurt_timer = 0.0
		if _move_state == MoveState.HURT:
			_move_state = MoveState.GROUND if is_on_floor() else MoveState.AIR
		if was_down:
			_hurt_iframes = maxf(_hurt_iframes, reaction.grace_sec)
		if is_on_floor():
			_air_jumps_left = movement_config.max_air_jumps if movement_config != null else 1
			_air_dashes_left = movement_config.air_dashes_per_airtime if movement_config != null else 1
			_used_double_jump = false
			_glide_timer = 0.0
		_last_fall_speed = 0.0
		return false
	if was_down:
		_hurt_iframes = maxf(_hurt_iframes, reaction.grace_sec)
		if hurtbox != null:
			hurtbox.set_invulnerable(true)
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	move_and_slide()
	_resolve_one_way_platforms()
	_recover_if_outside_map()
	_update_facing_sprite()
	return true


func _process_combat_input() -> void:
	if combat == null:
		return
	if _move_state == MoveState.HURT:
		return
	if Input.is_action_just_pressed("execute"):
		if combat.try_execute():
			return
	if Input.is_action_just_pressed("dash") and _dash_cooldown_timer <= 0.0:
		if Input.is_action_pressed("attack_light") and combat.try_dash_attack():
			_dash_cooldown_timer = movement_config.dash_cooldown if movement_config != null else 0.55
			return
		if combat.try_dodge() or _try_dash():
			return
	if Input.is_action_just_pressed("attack_light") and combat.try_counter():
		velocity.x *= 0.25
		return
	if Input.is_action_pressed("block"):
		combat.set_blocking(true)
	else:
		combat.set_blocking(false)
	if combat.is_attacking() or combat.is_dodging():
		if Input.is_action_just_pressed("attack_light"):
			combat.buffer_action(&"light")
		elif Input.is_action_just_pressed("attack_heavy"):
			combat.buffer_action(&"heavy")
		return
	if Input.is_action_just_pressed("attack_heavy"):
		if not is_on_floor() and Input.is_action_pressed("move_down"):
			combat.try_down_attack()
		else:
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
		if movement_config != null and (combat == null or not combat.is_attacking()):
			if _jump_held and absf(velocity.y) <= movement_config.apex_threshold:
				g *= movement_config.apex_gravity_scale
			elif velocity.y > 0.0:
				g *= movement_config.fall_gravity_scale
		velocity.y += g * delta
		velocity.y = minf(velocity.y, max_fall)
	elif velocity.y > 0.0:
		velocity.y = 0.0
	if not _jump_held and velocity.y < 0.0 and not _jump_cut_applied and _move_state != MoveState.DASH:
		var cut := movement_config.jump_cut_multiplier if movement_config != null else 0.42
		velocity.y *= cut
		_jump_cut_applied = true


func _process_glide(delta: float) -> void:
	var cfg := movement_config
	var g := (cfg.gravity if cfg != null else 640.0) * (cfg.glide_gravity_scale if cfg != null else 0.28)
	velocity.y += g * delta
	var max_fall := cfg.glide_max_fall_speed if cfg != null else 78.0
	velocity.y = minf(velocity.y, max_fall)
	_glide_timer += delta
	if energy != null and combat != null and combat.combat_config != null:
		energy.try_spend(combat.combat_config.cost_glide_per_sec * delta)
	var max_glide := cfg.glide_max_duration if cfg != null else 1.6
	if _glide_timer >= max_glide or is_on_floor():
		_move_state = MoveState.AIR if not is_on_floor() else MoveState.GROUND


func _wants_glide() -> bool:
	if not AbilityUnlock.is_unlocked("glide"):
		return false
	if is_on_floor() or velocity.y <= 0.0:
		return false
	if combat != null and (combat.is_attacking() or combat.is_dodging()):
		return false
	return Input.is_action_pressed("glide") or Input.is_action_pressed("jump")


func _try_start_glide() -> void:
	if _move_state == MoveState.DASH or _move_state == MoveState.HURT:
		return
	if _wants_glide():
		_move_state = MoveState.GLIDE


func _process_horizontal(delta: float) -> void:
	if combat != null and combat.is_attacking():
		_move_input = 0.0
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		return
	var direction: float = scripted_axis if scripted_input_enabled else Input.get_axis("move_left", "move_right")
	_move_input = direction
	var on_floor := is_on_floor()
	var cfg := movement_config
	var speed := cfg.move_speed if cfg != null else 90.0
	if on_floor and absf(direction) >= (cfg.run_threshold if cfg != null else 0.92):
		speed = cfg.run_speed if cfg != null else speed
	if combat != null and combat.is_blocking():
		var block_scale := 0.25
		if combat.combat_config != null:
			block_scale = combat.combat_config.block_move_scale
		speed = (cfg.move_speed if cfg != null else 90.0) * block_scale
	if _land_timer > 0.0:
		speed *= cfg.land_speed_scale if cfg != null else 0.45
	if _move_state == MoveState.GLIDE:
		speed *= cfg.glide_horizontal_control if cfg != null else 0.7
	var target_speed := speed * direction
	var accel := 900.0
	var decel := 900.0
	if cfg != null:
		accel = cfg.ground_accel if on_floor else cfg.air_accel * cfg.air_control_multiplier
		decel = cfg.ground_decel if on_floor else cfg.air_decel
	if direction != 0.0:
		if cfg != null and on_floor:
			if absf(velocity.x) < 1.0:
				velocity.x = target_speed * cfg.start_impulse_ratio
			elif signf(velocity.x) != signf(direction):
				accel *= cfg.turn_accel_scale
			elif absf(velocity.x) > absf(target_speed) * 0.7:
				accel *= cfg.top_speed_accel_scale
		velocity.x = move_toward(velocity.x, target_speed, accel * delta)
		if signf(direction) != _facing:
			_facing = signf(direction)
			turned.emit(_facing)
	elif absf(velocity.x) > 0.1:
		if cfg != null and on_floor and absf(velocity.x) < cfg.move_speed * 0.4:
			decel *= cfg.settle_decel_scale
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
	else:
		velocity.x = 0.0


func _try_jump() -> void:
	if movement_config == null:
		return
	var can_ground_jump := _coyote_timer > 0.0 and AbilityUnlock.is_unlocked("jump")
	var can_air_jump := not is_on_floor() and _air_jumps_left > 0 and AbilityUnlock.is_unlocked("double_jump")
	if _jump_buffer_timer > 0.0 and (can_ground_jump or can_air_jump):
		var is_double: bool = not can_ground_jump and can_air_jump
		if is_double:
			velocity.y = movement_config.double_jump_velocity
			_air_jumps_left -= 1
			_used_double_jump = true
		else:
			velocity.y = movement_config.jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_jump_held = true
		_jump_cut_applied = false
		_land_timer = 0.0
		if _move_state == MoveState.LAND:
			_move_state = MoveState.AIR
		jumped.emit(is_double)
		if CombatFeedback != null:
			CombatFeedback.play_sfx("alia_effort")


func _try_dash() -> bool:
	if movement_config == null or _dash_cooldown_timer > 0.0:
		return false
	if not AbilityUnlock.is_unlocked("dash"):
		return false
	var airborne := not is_on_floor()
	if airborne:
		if not AbilityUnlock.is_unlocked("air_dash") or _air_dashes_left <= 0:
			return false
		_air_dashes_left -= 1
		_dash_timer = movement_config.air_dash_duration
		velocity = Vector2(_facing * movement_config.air_dash_speed, 0.0)
		_dash_is_air = true
	else:
		_dash_timer = movement_config.dash_duration
		velocity = Vector2(_facing * movement_config.dash_speed, 0.0)
		_dash_is_air = false
	_dash_cooldown_timer = movement_config.dash_cooldown
	_move_state = MoveState.DASH
	_land_timer = 0.0
	_begin_dash_curve()
	return true


func _begin_dash_curve() -> void:
	_dash_total = _dash_timer
	_dash_base_speed = velocity.x
	dash_started.emit(_facing)


func begin_dodge(duration: float) -> void:
	_move_state = MoveState.DASH
	_dash_timer = duration
	velocity = Vector2(_facing * (movement_config.dash_speed * 0.85 if movement_config != null else 220.0), 0.0)
	_begin_dash_curve()


func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	if _dash_is_air:
		velocity.y = 0.0
	var ease_window: float = _dash_total * movement_config.dash_ease_ratio if movement_config != null else 0.0
	if ease_window > 0.0 and _dash_timer < ease_window and velocity.x != 0.0:
		var t: float = clampf(1.0 - _dash_timer / ease_window, 0.0, 1.0)
		velocity.x = _dash_base_speed * lerpf(1.0, movement_config.dash_exit_scale, t)
	if _dash_timer <= 0.0:
		_move_state = MoveState.AIR if not is_on_floor() else MoveState.GROUND
		if ease_window > 0.0 and velocity.x != 0.0:
			velocity.x = _dash_base_speed * 0.5
		else:
			velocity.x *= 0.5
		_dash_is_air = false
		dash_ended.emit()


func get_facing_sign() -> float:
	return _facing


func get_move_input() -> float:
	return _move_input


func get_horizontal_speed() -> float:
	return velocity.x


func get_move_state_name() -> String:
	return MoveState.keys()[_move_state]


func used_double_jump() -> bool:
	return _used_double_jump


func is_gliding() -> bool:
	return _move_state == MoveState.GLIDE


func is_running() -> bool:
	if movement_config == null:
		return absf(velocity.x) > 120.0
	return is_on_floor() and absf(velocity.x) >= movement_config.run_speed * 0.85


func idle_time() -> float:
	return _idle_timer


func get_debug_state() -> String:
	var combat_txt := ""
	if combat != null:
		combat_txt = " | %s" % str(combat.debug_snapshot())
	var energy_txt := ""
	if energy != null:
		energy_txt = " | EN %.0f/%.0f" % [energy.current_energy, energy.max_energy]
	return "%s%s%s" % [get_move_state_name(), combat_txt, energy_txt]


func set_hurt_invulnerable(value: bool) -> void:
	if hurtbox != null:
		# Terminar un dash o reiniciar el combate no anula la invulnerabilidad tras un golpe.
		hurtbox.set_invulnerable(value or _hurt_iframes > 0.0 or _move_state == MoveState.DEAD)


func clear_reaction() -> void:
	reaction.reset()
	_hurt_timer = 0.0
	_hurt_iframes = 0.0
	_knockback_velocity = Vector2.ZERO
	if _move_state == MoveState.HURT:
		_move_state = MoveState.GROUND if is_on_floor() else MoveState.AIR


func _update_facing_sprite() -> void:
	if sprite != null and _facing != 0.0:
		sprite.flip_h = _facing < 0.0


func _update_move_state(was_on_floor: bool) -> void:
	if _move_state == MoveState.DASH or _move_state == MoveState.HURT or _move_state == MoveState.DEAD or _move_state == MoveState.GLIDE:
		if _move_state == MoveState.GLIDE and is_on_floor():
			_begin_land()
		return
	if was_on_floor != is_on_floor() and is_on_floor():
		_begin_land()
		_air_jumps_left = movement_config.max_air_jumps if movement_config != null else 1
		return
	if _land_timer > 0.0 and is_on_floor():
		_move_state = MoveState.LAND
		return
	_move_state = MoveState.GROUND if is_on_floor() else MoveState.AIR


func _begin_land() -> void:
	var threshold := movement_config.land_min_fall_speed if movement_config != null else 180.0
	var recovery := movement_config.land_recovery_sec if movement_config != null else 0.1
	landed.emit(_last_fall_speed)
	if CombatFeedback != null and _last_fall_speed >= threshold:
		CombatFeedback.play_sfx("alia_land", 0.04)
	if _last_fall_speed >= threshold:
		_land_timer = recovery
		_move_state = MoveState.LAND
	else:
		_move_state = MoveState.GROUND
		_land_timer = 0.0
	_last_fall_speed = 0.0


func _update_idle_timer(delta: float) -> void:
	if _move_state == MoveState.GROUND and absf(velocity.x) < 8.0:
		_idle_timer += delta
	else:
		_idle_timer = 0.0


func is_guarding() -> bool:
	return combat != null and combat.is_blocking()


func modify_incoming_damage(amount: int, _hitbox: HitboxComponent) -> int:
	var mitigated := amount
	_blocked_hit = false
	if combat != null:
		_blocked_hit = combat.is_blocking()
		mitigated = combat.apply_block_mitigation(amount)
	if mitigated <= 0:
		# Un parry anula el daño en cualquier estado del Juicio.
		return 0
	if JudgmentSystem != null:
		mitigated = JudgmentSystem.scale_incoming(mitigated)
	return mitigated


func _ensure_judgment_visual() -> void:
	if get_node_or_null("JudgmentVisual") != null:
		return
	var visual := JudgmentVisual.new()
	visual.name = "JudgmentVisual"
	add_child(visual)


func _unhandled_input(event: InputEvent) -> void:
	if reaction.is_knockdown():
		return
	if event.is_action_pressed("weapon_cycle") and AliaLoadout != null:
		AliaLoadout.cycle_weapon()
		return
	if event.is_action_pressed("judgment_ability"):
		# Q sigue siendo el Juicio cuando ese estado tiene habilidad. Si no, dispara la Llama.
		var used_judgment: bool = JudgmentSystem != null and JudgmentSystem.try_route_ability(self)
		if not used_judgment:
			var flame := get_node_or_null("AbyssFlame") as AbyssFlame
			if flame != null:
				flame.try_fire(self)


func on_perfect_defense(_hitbox: HitboxComponent) -> void:
	pass


func apply_knockback_from_hit(hitbox: HitboxComponent) -> void:
	# La reacción ya se resolvió en _on_damaged.
	if hitbox == null or reaction.is_active() or _move_state == MoveState.DEAD:
		return
	_knockback_velocity = Vector2(hitbox.knockback_x, 0.0)


func _on_damaged(amount: int, _team: StringName) -> void:
	if amount <= 0:
		return
	if CombatFeedback != null:
		CombatFeedback.play_sfx("alia_hurt", 0.04)
	if _move_state == MoveState.DEAD:
		# El golpe letal no sustituye la muerte por una reacción.
		EventBus.player_damaged.emit(amount, 0)
		_persist_health()
		return
	var hitbox: HitboxComponent = damageable.current_hitbox if damageable != null else null
	var dir: float = -_facing
	if hitbox != null and hitbox.knockback_x != 0.0:
		dir = signf(hitbox.knockback_x)
	_hurt_timer = movement_config.hurt_lock_sec if movement_config != null else 0.22
	_hurt_iframes = movement_config.hurt_i_frames_sec if movement_config != null else 0.45
	_knockback_velocity = Vector2.ZERO
	if _move_state == MoveState.DASH:
		_dash_is_air = false
		dash_ended.emit()
	if hitbox != null and _blocked_hit:
		# Bloquear absorbe el golpe sin soltar la guardia.
		_hurt_timer = 0.0
		_hurt_iframes = minf(_hurt_iframes, 0.2)
		reaction.start_block(self, dir)
	else:
		_move_state = MoveState.HURT
		if combat != null:
			combat.reset_combat()
		if hitbox != null and hitbox.knockdown and reaction.cooldown <= 0.0 and not reaction.is_knockdown():
			_facing = -dir
			reaction.start_heavy(self, dir)
			_hurt_iframes = maxf(_hurt_iframes, reaction.grace_sec)
		else:
			reaction.start_light(self, dir, _hurt_timer)
	_blocked_hit = false
	if hurtbox != null:
		hurtbox.set_invulnerable(true)
	EventBus.player_damaged.emit(amount, health.current_health if health != null else 0)
	_persist_health()


func _on_health_depleted() -> void:
	_move_state = MoveState.DEAD
	velocity = Vector2.ZERO
	clear_reaction()
	if combat != null:
		combat.reset_combat()
	if hurtbox != null:
		hurtbox.set_invulnerable(true)
	EventBus.player_died.emit()
	call_deferred("_respawn_after_death")


func _respawn_after_death() -> void:
	await get_tree().create_timer(0.8).timeout
	_respawn_at(_respawn_pos)


func _respawn_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_move_state = MoveState.GROUND
	clear_reaction()
	_land_timer = 0.0
	_move_input = 0.0
	locomotion_reset.emit()
	if health != null:
		health.reset_health()
	if combat != null:
		combat.reset_combat()
	if energy != null:
		energy.reset_energy()
	if hurtbox != null:
		hurtbox.set_invulnerable(false)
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
		var saved_respawn := Vector2(save.last_respawn_x, save.last_respawn_y)
		var scene_path := _room_scene_path()
		if SaveGameData.is_playable_position(saved_respawn, scene_path):
			_respawn_pos = saved_respawn
		else:
			_respawn_pos = SaveGameData.fallback_position(save, scene_path)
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


func _room_scene_path() -> String:
	# Empieza en el padre: la propia escena de ALIA no identifica la sala.
	var node: Node = get_parent()
	while node != null:
		if node.scene_file_path != "":
			return node.scene_file_path
		node = node.get_parent()
	if get_tree() != null and get_tree().current_scene != null:
		return get_tree().current_scene.scene_file_path
	return ""


func _recover_if_outside_map() -> void:
	var scene_path := _room_scene_path()
	if SaveGameData.is_playable_position(global_position, scene_path):
		return
	var safe := _respawn_pos
	if not SaveGameData.is_playable_position(safe, scene_path):
		safe = SaveGameData.COSTA_RESPAWN
	global_position = safe
	velocity = Vector2.ZERO
	if _move_state == MoveState.DASH:
		_dash_timer = 0.0
		_dash_is_air = false
		dash_ended.emit()
	_move_state = MoveState.GROUND
	_last_fall_speed = 0.0
	_glide_timer = 0.0
	_jump_buffer_timer = 0.0
	clear_reaction()
	locomotion_reset.emit()
	# Reaparecer fuera del mapa no borra derrotas ni el resto del progreso.
	var save := SaveManager.read_save(0)
	save.player_position_x = safe.x
	save.player_position_y = safe.y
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
