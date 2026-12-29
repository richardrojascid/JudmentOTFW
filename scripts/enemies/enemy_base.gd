class_name EnemyBase
extends CharacterBody2D

## Enemigo provisional reutilizable. V0.1.2 añade maniquí, aturdimiento y ejecución.

enum Archetype { CONDEMNED_SOLDIER, WINGED_CREATURE, CORRUPT_GUARDIAN, TRAINING_DUMMY }
enum AIState { IDLE, PATROL, CHASE, ATTACK, RETURN, DIVE, RECOVER, STUNNED }

@export var archetype: Archetype = Archetype.CONDEMNED_SOLDIER
@export var max_health: int = 30
@export var move_speed: float = 55.0
@export var chase_speed: float = 90.0
@export var attack_damage: int = 12
@export var soul_drop: int = 3
@export var patrol_distance: float = 72.0
@export var detect_radius: float = 140.0
@export var home_position: Vector2 = Vector2.ZERO
@export var execute_health_ratio: float = 0.32

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var health: HealthComponent = $HealthComponent
@onready var damageable: Damageable = $Damageable
@onready var telegraph: ColorRect = $Telegraph

var _state: AIState = AIState.PATROL
var _state_timer: float = 0.0
var _patrol_origin: float = 0.0
var _facing: float = 1.0
var _target: Node2D
var _attack_cooldown: float = 0.0
var _vulnerable_window: float = 0.0
var _stun_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("enemies")
	_patrol_origin = global_position.x
	if home_position == Vector2.ZERO:
		home_position = global_position
	if health != null:
		health.max_health = max_health
		health.enabled = true
		health.depleted.connect(_on_depleted)
	if hurtbox != null:
		hurtbox.team = &"enemy"
		hurtbox.invulnerable = false
	if attack_hitbox != null:
		attack_hitbox.team = &"enemy"
		attack_hitbox.set_active(false)
	_apply_archetype_defaults()
	_hide_telegraph()


func _apply_archetype_defaults() -> void:
	match archetype:
		Archetype.CONDEMNED_SOLDIER:
			max_health = 28
			move_speed = 50.0
			chase_speed = 82.0
			attack_damage = 10
			soul_drop = 2
		Archetype.WINGED_CREATURE:
			max_health = 20
			move_speed = 70.0
			chase_speed = 120.0
			attack_damage = 14
			soul_drop = 3
		Archetype.CORRUPT_GUARDIAN:
			max_health = 60
			move_speed = 28.0
			chase_speed = 42.0
			attack_damage = 22
			soul_drop = 6
		Archetype.TRAINING_DUMMY:
			max_health = 160
			move_speed = 0.0
			chase_speed = 0.0
			attack_damage = 0
			soul_drop = 0
			detect_radius = 0.0
	if health != null:
		health.max_health = max_health
		health.reset_health()


func is_executable() -> bool:
	if health == null or health.max_health <= 0:
		return false
	if _stun_timer > 0.0:
		return true
	var ratio := float(health.current_health) / float(health.max_health)
	return ratio <= execute_health_ratio


func is_stunned() -> bool:
	return _stun_timer > 0.0


func apply_stun(duration: float) -> void:
	if duration <= 0.0:
		return
	_stun_timer = maxf(_stun_timer, duration)
	_state = AIState.STUNNED
	_end_attack()
	EventBus.enemy_stunned.emit(global_position)


func apply_stun_from_hit(hitbox: HitboxComponent) -> void:
	if hitbox == null:
		return
	apply_stun(hitbox.stun_sec)


func apply_knockback_from_hit(hitbox: HitboxComponent) -> void:
	if hitbox == null:
		return
	_knockback = Vector2(hitbox.knockback_x, hitbox.knockback_y if hitbox.knockback_y != 0.0 else -28.0)


func receive_execute(amount: int) -> void:
	if health == null:
		return
	health.apply_damage(maxi(amount, health.current_health))


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_vulnerable_window = maxf(_vulnerable_window - delta, 0.0)
	_stun_timer = maxf(_stun_timer - delta, 0.0)
	if hurtbox != null and archetype == Archetype.CORRUPT_GUARDIAN:
		hurtbox.invulnerable = _vulnerable_window <= 0.0
	_target = get_tree().get_first_node_in_group("alia_marker") as Node2D
	if _stun_timer > 0.0:
		_tick_stun(delta)
		move_and_slide()
		_update_sprite()
		return
	_state_timer -= delta
	match archetype:
		Archetype.CONDEMNED_SOLDIER:
			_tick_soldier(delta)
		Archetype.WINGED_CREATURE:
			_tick_winged(delta)
		Archetype.CORRUPT_GUARDIAN:
			_tick_guardian(delta)
		Archetype.TRAINING_DUMMY:
			_tick_dummy(delta)
	if _knockback.length_squared() > 4.0:
		velocity += _knockback
		_knockback = _knockback.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	move_and_slide()
	_update_sprite()


func _tick_stun(delta: float) -> void:
	if archetype != Archetype.WINGED_CREATURE:
		velocity.y += 640.0 * delta
		if is_on_floor():
			velocity.y = 0.0
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	if sprite != null:
		sprite.modulate = Color(1.2, 1.1, 0.55, 1)


func _tick_dummy(delta: float) -> void:
	velocity.y += 640.0 * delta
	if is_on_floor():
		velocity.y = 0.0
	velocity.x = 0.0
	if sprite != null:
		sprite.modulate = Color(1, 1, 1, 1)


func _tick_soldier(delta: float) -> void:
	if sprite != null:
		sprite.modulate = Color(1, 1, 1, 1)
	velocity.y += 640.0 * delta
	if is_on_floor():
		velocity.y = 0.0
	var player_dist := _player_distance()
	match _state:
		AIState.PATROL, AIState.IDLE:
			_patrol_horizontal(move_speed)
			if player_dist < detect_radius:
				_set_state(AIState.CHASE)
		AIState.CHASE:
			_chase_player(chase_speed)
			if player_dist > detect_radius * 1.35:
				_set_state(AIState.RETURN)
			elif player_dist < 36.0 and _attack_cooldown <= 0.0:
				_begin_melee_attack(0.35, 0.42)
		AIState.RETURN:
			_move_toward_x(home_position.x, move_speed)
			if absf(global_position.x - home_position.x) < 4.0:
				_set_state(AIState.PATROL)
		AIState.ATTACK:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_end_attack()
				_set_state(AIState.CHASE)
		AIState.STUNNED:
			pass


func _tick_winged(delta: float) -> void:
	if sprite != null:
		sprite.modulate = Color(1, 1, 1, 1)
	var player_dist := _player_distance()
	match _state:
		AIState.PATROL, AIState.IDLE:
			global_position.y += sin(Time.get_ticks_msec() * 0.002) * 0.15
			_patrol_horizontal(move_speed * 0.7)
			if player_dist < detect_radius:
				_set_state(AIState.CHASE)
		AIState.CHASE:
			if _target != null:
				var dir := signf(_target.global_position.x - global_position.x)
				velocity.x = dir * chase_speed
				_facing = dir
			if player_dist < 64.0 and _attack_cooldown <= 0.0:
				_set_state(AIState.DIVE)
				_show_telegraph(0.35)
				_state_timer = 0.35
		AIState.DIVE:
			if _state_timer > 0.0:
				velocity *= 0.9
			else:
				if _target != null:
					var dive_dir := (_target.global_position - global_position).normalized()
					velocity = dive_dir * 200.0
				_begin_melee_attack(0.2, 0.28)
				_set_state(AIState.RECOVER)
				_state_timer = 0.4
		AIState.RECOVER:
			velocity *= 0.92
			if _state_timer <= 0.0:
				_set_state(AIState.CHASE)
		_:
			pass


func _tick_guardian(delta: float) -> void:
	if sprite != null:
		sprite.modulate = Color(1, 1, 1, 1)
	velocity.y += 640.0 * delta
	if is_on_floor():
		velocity.y = 0.0
	var player_dist := _player_distance()
	match _state:
		AIState.IDLE, AIState.PATROL:
			velocity.x = 0.0
			if player_dist < detect_radius * 0.85:
				_set_state(AIState.CHASE)
		AIState.CHASE:
			_chase_player(chase_speed)
			if player_dist < 48.0 and _attack_cooldown <= 0.0:
				_show_telegraph(0.55)
				_begin_melee_attack(0.55, 0.7)
				_vulnerable_window = 0.45
		AIState.ATTACK:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_end_attack()
				_set_state(AIState.IDLE)
		_:
			pass


func _patrol_horizontal(speed: float) -> void:
	var left := _patrol_origin - patrol_distance
	var right := _patrol_origin + patrol_distance
	if global_position.x <= left:
		_facing = 1.0
	elif global_position.x >= right:
		_facing = -1.0
	velocity.x = _facing * speed


func _chase_player(speed: float) -> void:
	if _target == null:
		return
	var dir := signf(_target.global_position.x - global_position.x)
	velocity.x = dir * speed
	_facing = dir


func _move_toward_x(x: float, speed: float) -> void:
	var dir := signf(x - global_position.x)
	if absf(x - global_position.x) < 2.0:
		velocity.x = 0.0
	else:
		velocity.x = dir * speed
		_facing = dir


func _begin_melee_attack(windup: float, active: float) -> void:
	_set_state(AIState.ATTACK)
	_state_timer = windup + active
	_attack_cooldown = 1.1 if archetype != Archetype.CORRUPT_GUARDIAN else 1.8
	call_deferred("_activate_attack_after", windup)


func _activate_attack_after(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if _stun_timer > 0.0:
		return
	if attack_hitbox != null:
		attack_hitbox.damage = attack_damage
		attack_hitbox.knockback_x = 90.0 * _facing
		attack_hitbox.set_active(true)
		await get_tree().create_timer(0.18).timeout
		_end_attack()


func _end_attack() -> void:
	if attack_hitbox != null:
		attack_hitbox.set_active(false)
	_hide_telegraph()


func _set_state(next: AIState) -> void:
	_state = next
	_state_timer = 0.0


func _player_distance() -> float:
	if _target == null:
		return 9999.0
	return global_position.distance_to(_target.global_position)


func _on_depleted() -> void:
	EventBus.enemy_vanished.emit(global_position)
	_spawn_souls()
	queue_free()


func _spawn_souls() -> void:
	if soul_drop <= 0:
		return
	var scene := load("res://scenes/interactables/soul_pickup.tscn") as PackedScene
	if scene == null:
		return
	var pickup := scene.instantiate() as Node2D
	pickup.global_position = global_position
	pickup.set("soul_amount", soul_drop)
	get_parent().add_child(pickup)


func _show_telegraph(duration: float) -> void:
	if telegraph == null:
		return
	telegraph.visible = true
	telegraph.modulate.a = 0.75
	_state_timer = duration


func _hide_telegraph() -> void:
	if telegraph != null:
		telegraph.visible = false


func _update_sprite() -> void:
	if sprite != null and _facing != 0.0:
		sprite.flip_h = _facing < 0.0
	if sprite != null and is_executable():
		sprite.modulate = Color(1.15, 0.85, 0.55, 1)
