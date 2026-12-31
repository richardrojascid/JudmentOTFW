class_name EnemyBase
extends CharacterBody2D

## Controlador de enemigo V0.1.3. Equivale a EnemyController y reutiliza hitboxes, hurtboxes y salud.

enum Archetype { CONDEMNED_SOLDIER, WINGED_CREATURE, CORRUPT_GUARDIAN, TRAINING_DUMMY, WANDERING_SOUL, ABYSS_HERALD }
enum AIState { IDLE, PATROL, ALERT, CHASE, TELEGRAPH, ATTACK, RECOVERY, STAGGER, RETREAT, DEATH, RETURN, INTRO }

const SLEEP_DISTANCE: float = 520.0
const EXECUTE_HEALTH_RATIO: float = 0.32

@export var archetype: Archetype = Archetype.CONDEMNED_SOLDIER
@export var enemy_id: String = ""
@export var stats: EnemyStats
@export var max_health: int = 30
@export var move_speed: float = 55.0
@export var chase_speed: float = 90.0
@export var attack_damage: int = 12
@export var soul_drop: int = 3
@export var patrol_distance: float = 72.0
@export var detect_radius: float = 140.0
@export var home_position: Vector2 = Vector2.ZERO
@export var execute_health_ratio: float = EXECUTE_HEALTH_RATIO
@export var spawn_key: String = ""

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var health: HealthComponent = $HealthComponent
@onready var damageable: Damageable = $Damageable
@onready var telegraph: ColorRect = $Telegraph

var brain: EnemyBrain
var movement: EnemyMovement
var combat: EnemyCombat
var animation: EnemyAnimation
var sensors: EnemySensors
var rewards: EnemyRewards
var enemy_health: EnemyHealth
var facing_controller: EnemyFacing
var weapon_anchor: Node2D

var stun_timer: float = 0.0
var block_timer: float = 0.0
var _sleeping: bool = false
var _dead: bool = false
var _configured: bool = false
var _defeat_left: float = 0.0
var boss_profile: BossFightProfile
var _last_source: StringName = &""


func _ready() -> void:
	add_to_group("enemies")
	z_index = 6
	if home_position == Vector2.ZERO:
		home_position = global_position
	_resolve_stats()
	_configure_nodes()
	_build_components()
	if Bestiary != null and stats != null and not stats.is_dummy:
		Bestiary.discover(stats.enemy_id)
	if health != null and not health.depleted.is_connected(_on_depleted):
		health.depleted.connect(_on_depleted)
	if damageable != null and not damageable.damaged.is_connected(_on_damaged_sfx):
		damageable.damaged.connect(_on_damaged_sfx)
	if EventBus != null and not EventBus.combat_parried.is_connected(_on_player_parried):
		EventBus.combat_parried.connect(_on_player_parried)


func _resolve_stats() -> void:
	if enemy_id == "":
		enemy_id = EnemyFactory.id_from_archetype(int(archetype))
	else:
		archetype = EnemyFactory.archetype_from_id(enemy_id) as Archetype
	if stats == null:
		var loaded := EnemyStats.for_id(enemy_id)
		stats = loaded.duplicate(true) as EnemyStats if loaded != null else EnemyStats._builtin(enemy_id)
	max_health = stats.max_health
	move_speed = stats.move_speed
	chase_speed = stats.chase_speed
	attack_damage = stats.damage
	soul_drop = stats.soul_drop
	patrol_distance = stats.patrol_distance
	detect_radius = stats.detect_radius


func _configure_nodes() -> void:
	if health != null:
		health.max_health = stats.max_health
		health.enabled = true
		health.reset_health()
	if hurtbox != null:
		hurtbox.team = &"enemy"
		hurtbox.invulnerable = false
	if attack_hitbox != null:
		attack_hitbox.team = &"enemy"
		attack_hitbox.damage = stats.damage
		attack_hitbox.active = false
		attack_hitbox.set_deferred("monitoring", false)
		var attack_shape := attack_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if attack_shape != null and attack_shape.shape != null:
			attack_shape.shape = attack_shape.shape.duplicate()
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(stats.texture_path):
			sprite.texture = load(stats.texture_path)
		sprite.position = stats.sprite_offset
		if stats.is_miniboss:
			sprite.modulate = Color(1, 1, 1, 1)
	_apply_body_sizes()
	if telegraph != null:
		telegraph.visible = false
	if stats.flying:
		# Los voladores atraviesan plataformas para descender y alcanzar a ALIA en el suelo.
		collision_mask = 0
	_ensure_name_label()
	_configured = true


func _ensure_name_label() -> void:
	if stats == null or stats.is_dummy:
		return
	var existing := get_node_or_null("NameLabel") as Label
	if existing == null:
		existing = Label.new()
		existing.name = "NameLabel"
		existing.add_theme_font_size_override("font_size", 7)
		existing.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 0.95))
		existing.z_index = 8
		add_child(existing)
	existing.position = Vector2(-28, -stats.body_size.y - 18)
	existing.text = LocalizationService.t(stats.display_name_key)


func _apply_body_sizes() -> void:
	var body_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body_shape != null:
		var rect := RectangleShape2D.new()
		rect.size = stats.body_size
		body_shape.shape = rect
		body_shape.position = Vector2(0, -stats.body_size.y * 0.45)
	var hurt_shape := hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D if hurtbox != null else null
	if hurt_shape != null:
		var href := RectangleShape2D.new()
		href.size = stats.body_size + Vector2(2, 2)
		hurt_shape.shape = href
		hurt_shape.position = Vector2(0, -stats.body_size.y * 0.45)


func _build_components() -> void:
	enemy_health = EnemyHealth.new()
	enemy_health.name = "EnemyHealth"
	add_child(enemy_health)
	enemy_health.setup(health, stats)
	sensors = EnemySensors.new()
	sensors.name = "EnemySensors"
	add_child(sensors)
	sensors.setup(self, stats, home_position)
	movement = EnemyMovement.new()
	movement.name = "EnemyMovement"
	add_child(movement)
	movement.setup(self, stats)
	facing_controller = EnemyFacing.new()
	facing_controller.name = "EnemyFacing"
	add_child(facing_controller)
	movement.facing_controller = facing_controller
	combat = EnemyCombat.new()
	combat.name = "EnemyCombat"
	add_child(combat)
	combat.setup(self, stats, attack_hitbox, telegraph)
	if stats != null and stats.is_miniboss:
		boss_profile = BossFightProfile.for_id(stats.enemy_id)
		combat.boss_profile = boss_profile
		var mobility := HeraldMobility.new()
		mobility.name = "HeraldMobility"
		add_child(mobility)
		mobility.setup(self)
		var view := BossTelegraphView.new()
		view.name = "BossTelegraphView"
		add_child(view)
		combat.telegraph_view = view
	animation = EnemyAnimation.new()
	animation.name = "EnemyAnimation"
	add_child(animation)
	animation.setup(sprite, self)
	if animation.apply_visual_recovery(enemy_id, stats.flying, stats.body_size.y):
		var visual_h := stats.body_size.y
		if animation.uses_herald_visual():
			visual_h = EnemyAnimation.HERALD_TARGET_HEIGHT
		else:
			visual_h = animation.visual_height
		if telegraph != null:
			telegraph.offset_top = -visual_h - 12.0
			telegraph.offset_bottom = -visual_h - 4.0
		var label := get_node_or_null("NameLabel") as Label
		if label != null:
			label.position = Vector2(-28, -visual_h - 16.0)
	var native: float = stats.sprite_native_facing if animation.uses_visual_recovery() else stats.fallback_native_facing
	facing_controller.configure(native, stats.facing_tolerance, 1.0)
	facing_controller.bind_sprite(sprite)
	# Las armas actuales vienen pintadas en el sprite. Este anclaje orienta armas separadas futuras.
	weapon_anchor = Node2D.new()
	weapon_anchor.name = "WeaponAnchor"
	weapon_anchor.position = Vector2(stats.body_size.x * 0.5, -stats.body_size.y * 0.5)
	add_child(weapon_anchor)
	facing_controller.bind_anchor(weapon_anchor, stats.body_size.x * 0.5)
	animation.facing_controller = facing_controller
	rewards = EnemyRewards.new()
	rewards.name = "EnemyRewards"
	add_child(rewards)
	rewards.setup(stats)
	brain = EnemyBrain.new()
	brain.name = "EnemyBrain"
	add_child(brain)
	brain.setup(self, stats)
	if not stats.is_dummy and not stats.is_miniboss:
		var mark: EnemyAttackVfx = EnemyAttackVfx.new()
		mark.name = "AttackVfx"
		add_child(mark)
		mark.setup(self, animation.visual_height if animation.visual_height > 0.0 else stats.body_size.y)
		combat.telegraph_mark = mark


func _exit_tree() -> void:
	if combat != null and combat.boss_profile != null:
		combat._clear_hazards()


func get_facing_sign() -> float:
	return movement.facing if movement != null else 1.0


func get_ai_state_name() -> String:
	if brain == null:
		return "IDLE"
	return brain.state_name()


func is_executable() -> bool:
	if health == null or health.max_health <= 0:
		return false
	if _dead:
		return false
	# Un jefe solo se ejecuta con poca vida: un parry no basta para rematarlo.
	if stun_timer > 0.0 and (stats == null or not stats.is_miniboss):
		return true
	return enemy_health.ratio() <= execute_health_ratio if enemy_health != null else false


func is_stunned() -> bool:
	return stun_timer > 0.0


func apply_stun(duration: float) -> void:
	if duration <= 0.0 or _dead:
		return
	stun_timer = maxf(stun_timer, duration)
	if combat != null:
		combat.interrupt()
	if brain != null:
		brain.on_stagger()
	EventBus.enemy_stunned.emit(global_position)


func apply_stun_from_hit(hitbox: HitboxComponent) -> void:
	if hitbox == null:
		return
	if _boss_holds_ground(hitbox):
		return
	var duration := hitbox.stun_sec
	if stats != null:
		duration = maxf(duration, 0.0)
	if hitbox.attack_kind == &"heavy" or hitbox.attack_kind == &"counter":
		duration = maxf(duration, stats.stun_sec if stats != null else 0.45)
	apply_stun(duration)


func apply_knockback_from_hit(hitbox: HitboxComponent) -> void:
	if hitbox == null or movement == null or _boss_holds_ground(hitbox):
		return
	var lift: float = hitbox.knockback_y
	if lift == 0.0 and absf(hitbox.knockback_x) >= 100.0:
		# Pequeño salto solo en empujes fuertes; los golpes de enlace dejan al enemigo en el suelo.
		lift = -absf(hitbox.knockback_x) * 0.5
	movement.start_knockback(Vector2(hitbox.knockback_x, lift))


## Los golpes ligeros no cortan el fuego ni los tentáculos; K y el parry sí.
func _boss_holds_ground(hitbox: HitboxComponent) -> bool:
	if stats == null or not stats.is_miniboss or brain == null or hitbox.attack_kind not in [&"light", &"air"]:
		return false
	if brain.state == EnemyBrain.BrainState.TELEGRAPH:
		return brain.announced_pattern in [BossPatternCatalog.FIRE, BossPatternCatalog.TENTACLES]
	if brain.state == EnemyBrain.BrainState.ATTACK:
		return combat._pattern in [BossPatternCatalog.FIRE, BossPatternCatalog.TENTACLES]
	return false


func note_hit_source(team: StringName) -> void:
	_last_source = team
	# La autoría solo vale para el golpe en curso.
	set_deferred("_last_source", &"")
	if animation != null and health != null and health.current_health > 0:
		animation.flash_hit(-get_facing_sign())


## Predice si el golpe será bloqueado por completo, sin aplicarlo.
func would_block(hitbox: HitboxComponent) -> bool:
	return combat != null and combat.blocking and _is_frontal(hitbox)


func receive_execute(amount: int) -> void:
	if health == null:
		return
	_last_source = &"player"
	var before: int = health.current_health
	health.apply_damage(maxi(amount, health.current_health))
	var applied: int = before - health.current_health
	# La ejecución no pasa por la hurtbox. Sin este aviso, el golpe final no suena.
	if applied > 0:
		_on_damaged_sfx(applied, &"player")


func modify_incoming_damage(amount: int, hitbox: HitboxComponent) -> int:
	var result := amount
	if hitbox != null and hitbox.team == &"player" and JudgmentSystem != null:
		result = JudgmentSystem.scale_outgoing(result)
	if enemy_health != null:
		result = enemy_health.apply_resisted(result)
	if combat != null and combat.blocking and _is_frontal(hitbox):
		return 0
	if stats != null and stats.frontal_guard > 0.0 and _is_frontal(hitbox):
		var kind := hitbox.attack_kind if hitbox != null else &""
		if kind != &"heavy" and kind != &"counter" and kind != &"down":
			result = maxi(1, int(round(float(result) * (1.0 - stats.frontal_guard))))
		if brain != null and brain.state == EnemyBrain.BrainState.RECOVERY:
			result = int(round(float(result) * 1.35))
	if stats != null and stats.air_vulnerable and hitbox != null:
		if hitbox.attack_kind == &"air" or hitbox.attack_kind == &"down":
			result = int(round(float(result) * 1.45))
	if combat != null and combat.vulnerable:
		var window := 1.3
		if stats != null and stats.is_miniboss:
			if boss_profile == null:
				boss_profile = BossFightProfile.for_id(stats.enemy_id)
			window = boss_profile.vulnerability_multiplier
		result = int(round(float(result) * window))
	return result


func on_perfect_defense(_hitbox: HitboxComponent) -> void:
	pass


func reset_enemy() -> void:
	_dead = false
	_last_source = &""
	stun_timer = 0.0
	block_timer = 0.0
	global_position = home_position
	velocity = Vector2.ZERO
	if movement != null:
		movement.knockback = Vector2.ZERO
	if health != null:
		health.reset_health()
	if hurtbox != null:
		hurtbox.invulnerable = false
	if combat != null:
		combat.reset()
	if brain != null:
		brain.reset_brain()
	visible = true
	set_physics_process(true)
	_sleeping = false


func _physics_process(delta: float) -> void:
	if _dead:
		if _defeat_left > 0.0:
			_defeat_left -= delta
			if sprite != null:
				sprite.modulate = Color(0.45, 0.4, 0.42, clampf(_defeat_left / 0.4, 0.15, 0.8))
			if _defeat_left <= 0.0:
				queue_free()
		return
	_update_sleep()
	if _sleeping:
		return
	stun_timer = maxf(stun_timer - delta, 0.0)
	block_timer = maxf(block_timer - delta, 0.0)
	if block_timer <= 0.0 and combat != null:
		combat.blocking = false
	if sensors != null:
		sensors.tick()
		sensors.home = home_position
	if brain != null:
		brain.tick(delta)
		brain.notify_phase_from_health()
	if combat != null:
		combat.facing = get_facing_sign()
		combat.align_idle_hitbox(get_facing_sign())
		combat.tick(delta)
	var mobility := get_node_or_null("HeraldMobility") as HeraldMobility
	if mobility != null and mobility.busy():
		velocity = Vector2.ZERO
	elif movement != null:
		movement.apply_knockback(delta)
	move_and_slide()
	if stats != null and stats.flying:
		global_position.y = minf(global_position.y, 300.0)
	if animation != null:
		var vulnerable := combat.vulnerable if combat != null else false
		var blocking := combat.blocking if combat != null else false
		animation.tick(get_facing_sign(), get_ai_state_name(), is_executable(), blocking, vulnerable, delta)
	if hurtbox != null and stats != null and stats.frontal_guard > 0.0:
		hurtbox.invulnerable = false
	if mobility != null:
		mobility.tick(delta)


func _update_sleep() -> void:
	if stats != null and stats.is_miniboss:
		_sleeping = false
		return
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player == null:
		return
	var dist := global_position.distance_to(player.global_position)
	_sleeping = dist > SLEEP_DISTANCE
	if sprite != null:
		sprite.visible = not _sleeping or dist < SLEEP_DISTANCE + 80.0


func _is_frontal(hitbox: HitboxComponent) -> bool:
	if hitbox == null:
		return true
	var source := hitbox.get_parent()
	if source is Node2D:
		var from_left := (source as Node2D).global_position.x < global_position.x
		var facing_left := get_facing_sign() < 0.0
		return from_left == facing_left
	return true


func _on_player_parried(world_pos: Vector2) -> void:
	if _dead or stats == null or stats.is_dummy:
		return
	if global_position.distance_to(world_pos) > 72.0:
		return
	if brain != null and brain.state in [EnemyBrain.BrainState.TELEGRAPH, EnemyBrain.BrainState.ATTACK]:
		apply_stun(stats.stun_sec + 0.2)


func _on_damaged_sfx(_amount: int, _source_team: StringName) -> void:
	# El golpe que mata llega cuando _dead ya está marcado. Ese golpe también tiene que oírse.
	if CombatFeedback == null or stats == null:
		return
	match stats.enemy_id:
		"ruin_guardian":
			CombatFeedback.play_sfx("guardian_hurt")
		"winged_devourer":
			CombatFeedback.play_sfx("devourer_hurt")
		"abyss_herald":
			CombatFeedback.play_sfx("herald_hurt")
		_:
			CombatFeedback.play_sfx("soldier_hurt")


func _on_depleted() -> void:
	if _dead:
		return
	_dead = true
	if animation != null:
		animation.finish_herald()
	if brain != null:
		brain.on_death()
	if combat != null:
		combat.interrupt()
		if combat.telegraph_view != null:
			combat.telegraph_view.hide_marks()
	EventBus.enemy_vanished.emit(global_position)
	if _last_source == &"player" and stats != null and not stats.is_dummy:
		EventBus.enemy_killed_by_player.emit(global_position, enemy_id)
	if rewards != null:
		rewards.grant(global_position, get_parent())
	_persist_defeat()
	if stats != null and stats.is_miniboss:
		if boss_profile == null:
			boss_profile = BossFightProfile.for_id(stats.enemy_id)
		_defeat_left = boss_profile.defeat_sec
		return
	queue_free()


func _persist_defeat() -> void:
	if spawn_key == "":
		return
	var director := get_tree().get_first_node_in_group("encounter_director") as EncounterDirector
	if director != null:
		director.record_defeat(spawn_key)
	# La derrota del jefe la persiste únicamente su arena.


func is_dead() -> bool:
	return _dead
