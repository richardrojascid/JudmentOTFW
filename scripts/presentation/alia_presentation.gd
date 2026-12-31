class_name AliaPresentation
extends Node2D

## Presentación visual de ALIA, separada de la lógica de combate.
## V0.1.4 usa el atlas provisional de recuperación visual. No es animación final.

enum Appearance { BASE, EXPIACION, CONDENA }

signal locomotion_phase_changed(previous: String, current: String)
signal footstep(foot: int, at: Vector2, strength: float)

const SHEET_PATH := "res://assets/provisional/v012/sprites/alia_sheet_provisional.png"
const FALLBACK_SHEET := "res://assets/provisional/v011/sprites/alia_sheet_provisional.png"
const FRAME_W := 16
const FRAME_H := 32
const FRAME_INDEX := {
	"idle": 0, "idle_alt": 1, "walk": 2, "run": 3, "jump": 4, "double_jump": 5,
	"fall": 6, "land": 7, "dash": 8, "glide": 9, "light_1": 10, "light_2": 11,
	"light_3": 12, "heavy": 13, "air": 14, "down": 15, "block": 16, "parry": 17,
	"counter": 18, "hurt": 19, "death": 20, "execute": 21, "transform": 22, "wings": 23,
}

@export var appearance: Appearance = Appearance.BASE
@export var owner_path: NodePath = NodePath("..")

@onready var body_sprite: Sprite2D = $BodySprite
@onready var wing_sprite: Sprite2D = $WingSprite
@onready var appearance_layer: Sprite2D = $AppearanceLayer
@onready var weapon_trail: Line2D = $WeaponTrail
@onready var feathers: GPUParticles2D = $FeatherParticles
@onready var hair_anchor: Node2D = $HairAnchor
@onready var cloth_anchor: Node2D = $ClothAnchor
@onready var wing_anchor: Node2D = $WingAnchor

var _owner: CharacterBody2D
var _visual_state: String = "idle"
var _land_timer: float = 0.0
var _was_on_floor: bool = true
var _trail_points: PackedVector2Array = PackedVector2Array()
var _sheet: Texture2D
var _hair_phase: float = 0.0
var _recovery: bool = false
var _recovery_atlas: Texture2D
var _frame_timer: float = 0.0
var _frame_index: int = 0
var _current_pose: String = "idle_0"

var animator: AliaLocomotionAnimator = AliaLocomotionAnimator.new()
var secondary: AliaSecondaryMotion = AliaSecondaryMotion.new()
var rig: AliaRig = AliaRig.new()
var motion_vfx: AliaMotionVfx
var heavy_slash: AliaHeavySlashVfx
var light_slash: AliaLightSlashVfx
var _light_struck: bool = false
var hitbox_debug: HitboxDebugView
var _heavy_combat: AliaCombat
var playback_speed: float = 1.0
var paused: bool = false
var wind_override: bool = false
var _alia: AliaMarker
var _clip: String = "idle"
var _clip_time: float = 0.0
var _manual_clip: String = ""
var _manual_facing: float = 1.0
var _streak_timer: float = 0.0
var _weather: WeatherController
var idle_controller: AliaIdleController = AliaIdleController.new()
var body_renderer: AliaBodyRenderer
var combat_effects: Node2D
var motion_node: AliaMotionNode
var animation_node: AliaMotionNode
## Modo "antes" del laboratorio: render clásico y sin movimiento secundario.
var legacy_mode: bool = false
## El laboratorio puede ignorar la escala del perfil.
var ignore_quality: bool = false
var _input_seen: bool = false
var _heavy_struck: bool = false
var _feather_clock: float = 0.0
var _threat_timer: float = 0.0
var _threat_near: bool = false
var _facing_known: bool = false
var _look_back: bool = false
var turn: AliaTurnController = AliaTurnController.new()
var gait: AliaGait = AliaGait.new()
var _turn_known: bool = false
var _anchor_key: String = ""
## Compensa el avance del cuerpo mientras una pose de apoyo sigue en pantalla.
var _plant_pose: String = ""
var _plant_origin_x: float = 0.0
const PLANT_LIMIT: float = 28.0
const COMBAT_CLIPS: PackedStringArray = ["light_1", "light_2", "light_3", "heavy", "air", "down", "block", "parry", "counter", "execute", "transform"]
const REACTION_CLIPS: PackedStringArray = ["knockback", "knockdown_fall", "knockdown", "getup"]
const IDLE_BREAKERS: PackedStringArray = ["move_left", "move_right", "move_down", "jump", "attack_light", "attack_heavy", "dash", "block", "execute", "interact", "judgment_ability"]


func _ready() -> void:
	add_to_group("alia_presentation")
	_owner = get_node_or_null(owner_path) as CharacterBody2D
	if _owner == null:
		_owner = get_parent() as CharacterBody2D
	_recovery = VisualRecoveryCatalog.is_ready()
	if _recovery:
		_recovery_atlas = VisualRecoveryCatalog.alia_atlas()
	if ResourceLoader.exists(SHEET_PATH):
		_sheet = load(SHEET_PATH)
	elif ResourceLoader.exists(FALLBACK_SHEET):
		_sheet = load(FALLBACK_SHEET)
	_setup_sprite(body_sprite)
	_setup_sprite(wing_sprite)
	_setup_sprite(appearance_layer)
	if _recovery:
		if wing_sprite != null:
			wing_sprite.visible = false
		if appearance_layer != null:
			appearance_layer.visible = false
		var marker := get_parent().get_node_or_null("MarkerLabel") as Label if get_parent() != null else null
		if marker != null:
			marker.offset_top = -78.0
			marker.offset_bottom = -62.0
	if feathers != null:
		feathers.emitting = false
		if feathers.process_material == null:
			var mat := ParticleProcessMaterial.new()
			mat.particle_flag_disable_z = true
			mat.direction = Vector3(0, -1, 0)
			mat.spread = 70.0
			mat.initial_velocity_min = 12.0
			mat.initial_velocity_max = 28.0
			mat.gravity = Vector3(0, 30, 0)
			feathers.process_material = mat
	if weapon_trail != null:
		weapon_trail.clear_points()
		weapon_trail.z_index = 4
	_apply_appearance()
	var combat := _combat()
	if combat != null:
		if combat.has_signal("attack_started"):
			combat.attack_started.connect(_on_attack_started)
		if combat.has_signal("attack_finished"):
			combat.attack_finished.connect(_on_attack_finished)
		if combat.has_signal("attack_started") and not combat.attack_started.is_connected(_on_attack_started_sfx):
			combat.attack_started.connect(_on_attack_started_sfx)
	EventBus.alia_form_changed.connect(_on_form_changed)
	_setup_organic_animation()


func _setup_organic_animation() -> void:
	rig.build(self)
	motion_node = AliaMotionNode.new()
	motion_node.name = "SecondaryMotionController"
	motion_node.controller = secondary
	add_child(motion_node)
	animation_node = AliaMotionNode.new()
	animation_node.name = "AnimationController"
	animation_node.controller = animator
	animation_node.idle = idle_controller
	animation_node.turn = turn
	animation_node.gait = gait
	gait.stepped.connect(_on_step)
	animator.gait = gait
	add_child(animation_node)
	idle_controller.finished.connect(_on_idle_finished)
	motion_vfx = AliaMotionVfx.new()
	motion_vfx.name = "MotionVfx"
	add_child(motion_vfx)
	combat_effects = Node2D.new()
	combat_effects.name = "CombatEffects"
	add_child(combat_effects)
	heavy_slash = AliaHeavySlashVfx.new()
	heavy_slash.name = "HeavySlashVfx"
	heavy_slash.art_scale = 1.0 if _recovery else 0.55
	combat_effects.add_child(heavy_slash)
	if _recovery:
		AliaHeavySlashVfx.warm_up(_recovery_atlas, AliaAnimationLibrary.poses("heavy"))
	light_slash = AliaLightSlashVfx.new()
	light_slash.name = "LightSlashVfx"
	light_slash.art_scale = heavy_slash.art_scale
	combat_effects.add_child(light_slash)
	AliaLightSlashVfx.warm_up_light(_recovery_atlas if _recovery else null)
	_heavy_combat = _combat() as AliaCombat
	if _heavy_combat != null:
		hitbox_debug = HitboxDebugView.new()
		hitbox_debug.name = "HitboxDebugView"
		hitbox_debug.source = _heavy_combat.get_node_or_null("AttackHitboxes")
		add_child(hitbox_debug)
		# AliaCombat entra después en el árbol: sus @onready aún no existen.
		var heavy_box: HitboxComponent = _heavy_combat.get_node_or_null("AttackHitboxes/HeavyHitbox") as HitboxComponent
		if heavy_box != null:
			heavy_box.hit_hurtbox.connect(_on_heavy_hit)
		var light_box: HitboxComponent = _heavy_combat.get_node_or_null("AttackHitboxes/LightHitbox") as HitboxComponent
		if light_box != null:
			light_box.hit_hurtbox.connect(_on_light_hit)
	animator.phase_changed.connect(_on_phase_changed)
	if _recovery and body_sprite != null and AliaBodyRenderer.available():
		body_renderer = AliaBodyRenderer.new()
		body_renderer.name = "BodyRenderer"
		body_sprite.add_child(body_renderer)
		body_renderer.setup(body_sprite)
		if DisplayServer.get_name() != "headless":
			AliaBodyRenderer.warm_up()
	EventBus.graphics_profile_changed.connect(func(_id: String) -> void: refresh_quality())
	EventBus.secondary_motion_changed.connect(func(_id: String) -> void: refresh_quality())
	if AliaLoadout != null:
		AliaLoadout.weapon_changed.connect(_on_loadout_changed)
		AliaLoadout.outfit_changed.connect(_on_loadout_changed)
	refresh_quality()
	_alia = _owner as AliaMarker
	if _alia == null:
		return
	var damageable: Damageable = _alia.get_node_or_null("Damageable") as Damageable
	if damageable != null:
		damageable.damaged.connect(_on_owner_damaged)
	var cfg: PlayerMovementConfig = _alia.movement_config
	if cfg != null:
		animator.apex_threshold = cfg.apex_threshold
		animator.run_speed = cfg.run_speed
	_alia.jumped.connect(animator.notify_jump)
	_alia.jumped.connect(func(_double: bool) -> void: turn.interrupt("jump"))
	_alia.landed.connect(animator.notify_land)
	_alia.turned.connect(func(_dir: float) -> void: animator.notify_turn())
	_alia.dash_started.connect(_on_dash_started)
	_alia.locomotion_reset.connect(reset_locomotion)
	_alia.reaction.phase_changed.connect(_on_reaction_phase)


func _on_reaction_phase(phase: String) -> void:
	if phase == "down":
		motion_vfx.dust(_alia.global_position, 0.0, 8, 1.2)
		secondary.notify("land", 1.0)
		CombatFeedback.play_sfx("knockdown")
		CombatFeedback.request_camera_shake(2.0, 0.15)


func _on_loadout_changed(_id: String) -> void:
	AliaAnimationLibrary.clear_texture_cache()
	AliaBodyRenderer.clear_texture_cache()
	if body_renderer != null:
		body_renderer.pose = ""
		body_renderer.pose_stamp = ""
	if body_sprite != null and _recovery and _recovery_atlas != null and _current_pose != "":
		AliaAnimationLibrary.apply_pose(body_sprite, _recovery_atlas, _current_pose, _shown_facing())
		if body_renderer != null and body_renderer.active:
			body_renderer.show_pose(_current_pose, _shown_facing())


func refresh_quality() -> void:
	secondary.quality_scale = 1.0 if ignore_quality else SettingsManager.secondary_motion_scale()
	if legacy_mode:
		secondary.quality_scale = 0.0
	if body_renderer != null:
		body_renderer.set_active(not legacy_mode)
		if body_renderer.active and body_sprite.texture != null:
			body_renderer.show_pose(_current_pose, _shown_facing())
			body_renderer.apply_motion(secondary)
	if body_sprite != null and _recovery:
		_apply_filter()


func set_legacy_mode(value: bool) -> void:
	legacy_mode = value
	refresh_quality()


func _apply_filter() -> void:
	var hd: bool = body_renderer != null and body_renderer.active and SettingsManager.is_high_res_render()
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hd else CanvasItem.TEXTURE_FILTER_NEAREST


func _on_owner_damaged(amount: int, _team: StringName) -> void:
	if amount > 0:
		idle_controller.interrupt("damage")
		turn.interrupt("damage")
		secondary.notify("hurt")


func _on_idle_finished(_id: String, interrupted: bool) -> void:
	_clear_idle_pose()
	if interrupted and motion_vfx != null:
		motion_vfx.clear_feathers()


func _clear_idle_pose() -> void:
	secondary.wing_override = 0.0
	for ch: String in ["hair", "hair_mid", "hair_tip"]:
		secondary.spring(ch).bias = Vector2.ZERO
	if body_renderer != null:
		body_renderer.posture = Vector2.ZERO
		body_renderer.head_offset = Vector2.ZERO
		body_renderer.extra_spread = 0.0


## Cualquier tecla, botón o movimiento claro del stick corta la inactividad.
func _input(event: InputEvent) -> void:
	if _manual_clip != "":
		return
	var hit: bool = false
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		hit = event.is_pressed() and not event.is_echo()
	elif event is InputEventJoypadMotion:
		hit = absf((event as InputEventJoypadMotion).axis_value) > 0.4
	if hit:
		_input_seen = true
		idle_controller.interrupt("input")


## Reproduce una inactividad sin esperar el temporizador.
func play_idle_variation(id: String = "") -> String:
	_input_seen = false
	_feather_clock = 0.0
	return idle_controller.play(id)


func reset_locomotion() -> void:
	idle_controller.interrupt("reset")
	_facing_known = false
	_turn_known = false
	animator.reset()
	gait.reset()
	turn.reset(_facing_sign())
	secondary.reset()
	if motion_vfx != null:
		motion_vfx.clear()
	if heavy_slash != null:
		heavy_slash.clear()
	if light_slash != null:
		light_slash.clear()


func locomotion_phase() -> String:
	return animator.phase


func current_clip() -> String:
	return _clip


## Desplaza el sprite contra el avance para que la bota de apoyo no patine.
func _support_plant() -> float:
	if _manual_clip != "" or _owner == null or _clip not in ["walk", "run"]:
		_plant_pose = ""
		return 0.0
	var pose: String = AliaAnimationLibrary.pose_at(_clip, gait.frame())
	if pose != _plant_pose:
		_plant_pose = pose
		_plant_origin_x = _owner.global_position.x
		return 0.0
	var shift: float = _plant_origin_x - _owner.global_position.x
	return clampf(shift, -PLANT_LIMIT, PLANT_LIMIT)


func current_frame() -> int:
	return _frame_index


func clip_time() -> float:
	return _clip_time


## Modo manual del laboratorio: reproduce un clip sin depender de la física.
func play_manual(clip: String, facing: float = 1.0) -> void:
	_manual_clip = clip if AliaAnimationLibrary.has_clip(clip) else "idle"
	_manual_facing = -1.0 if facing < 0.0 else 1.0
	_clip = _manual_clip
	_clip_time = 0.0
	idle_controller.interrupt("manual")
	_clear_idle_pose()
	_feather_clock = 0.0
	_facing_known = false
	_turn_known = false
	gait.reset()
	if motion_vfx != null:
		motion_vfx.clear_feathers()
	if _manual_clip == "wing_flap":
		secondary.flap(1.0)
	elif _manual_clip == "air_power":
		secondary.air_power(1.0)
	elif _manual_clip in ["land", "brake", "turn", "double_jump", "jump_impulse", "hurt", "dash"]:
		secondary.facing = _manual_facing
		secondary.notify(_manual_clip)
	elif _manual_clip == "heavy" or _manual_clip.begins_with("light_"):
		secondary.facing = _manual_facing
		secondary.notify("attack_heavy" if _manual_clip in ["heavy", "light_3"] else "attack")
	if heavy_slash != null:
		heavy_slash.clear()
	if light_slash != null:
		light_slash.clear()
	_render_clip(0.0)


func stop_manual() -> void:
	_manual_clip = ""
	_clear_idle_pose()
	_facing_known = false
	_turn_known = false
	gait.reset()
	_clip_time = 0.0
	if heavy_slash != null:
		heavy_slash.clear()
	if light_slash != null:
		light_slash.clear()
	_clip = ""


func is_manual() -> bool:
	return _manual_clip != ""


func set_manual_facing(facing: float) -> void:
	_manual_facing = -1.0 if facing < 0.0 else 1.0
	_render_clip(0.0)


func step_frame(direction: int = 1) -> void:
	if _manual_clip == "":
		return
	var count: int = AliaAnimationLibrary.frame_count(_manual_clip)
	var frame_sec: float = 1.0 / AliaAnimationLibrary.fps(_manual_clip)
	if count > 1:
		var next: int = posmod(_frame_index + direction, count)
		_clip_time = (float(next) + 0.01) * frame_sec
	else:
		_clip_time = maxf(_clip_time + frame_sec * float(direction), 0.0)
	_render_clip(0.0)


func _on_dash_started(_direction: float) -> void:
	turn.interrupt("dash")
	_streak_timer = 0.0
	secondary.notify("dash")


func _on_phase_changed(_previous: String, current: String) -> void:
	locomotion_phase_changed.emit(_previous, current)
	if motion_vfx == null or _owner == null or _manual_clip != "":
		return
	var origin: Vector2 = _owner.global_position
	var facing: float = _facing_sign()
	match current:
		"start":
			motion_vfx.dust(origin, -facing, 3, 0.7)
			secondary.notify("start")
		"brake", "turn":
			motion_vfx.dust(origin, signf(_owner.velocity.x), 5, 1.0)
			if current == "brake":
				# Un toque breve para girar en el sitio no suma un frenado completo.
				secondary.notify("brake", 0.4 if turn.is_turning() and turn.duration > 0.28 else 1.0)
		"jump_impulse":
			motion_vfx.dust(origin, 0.0, 4, 0.8)
			secondary.notify("jump_impulse")
		"double_jump":
			motion_vfx.ring(origin)
			secondary.notify("double_jump")
			_burst_feathers(5)
		"land":
			motion_vfx.dust(origin, 0.0, 4 + int(animator.land_strength * 6.0), 0.6 + animator.land_strength)
			secondary.notify("land", 0.5 + 0.5 * animator.land_strength)
		"hurt":
			secondary.breathing.notify_combat()


func _facing_sign() -> float:
	if _manual_clip != "":
		return _manual_facing
	if _owner != null and _owner.has_method("get_facing_sign"):
		return -1.0 if float(_owner.call("get_facing_sign")) < 0.0 else 1.0
	return 1.0


func set_appearance(next: Appearance) -> void:
	appearance = next
	_apply_appearance()


func appearance_name() -> String:
	return Appearance.keys()[appearance]


func visual_state() -> String:
	return _visual_state


func current_pose() -> String:
	return _current_pose


func uses_visual_recovery() -> bool:
	return _recovery


func _process(delta: float) -> void:
	if _owner == null:
		return
	if _manual_clip != "":
		if not paused:
			_clip_time += delta * playback_speed
			if heavy_slash != null:
				heavy_slash.advance(delta * playback_speed)
			if light_slash != null:
				light_slash.advance(delta * playback_speed)
			_render_clip(delta * playback_speed)
		return
	if paused:
		return
	_land_timer = maxf(_land_timer - delta, 0.0)
	var on_floor := _owner.is_on_floor()
	if on_floor and not _was_on_floor:
		_land_timer = 0.12
		_burst_feathers(4)
	_was_on_floor = on_floor
	var next_state := _resolve_state()
	if next_state != _visual_state:
		_frame_index = 0
		_frame_timer = 0.0
	_visual_state = next_state
	_update_organic(delta)
	if _recovery and _recovery_atlas != null:
		_render_clip(delta)
	else:
		_advance_recovery_frame(delta)
		_apply_frame(_visual_state)
		_update_facing()
	_update_trail()
	_update_heavy_slash(delta)
	_update_light_slash(delta)
	_update_wings(delta)
	_update_secondary_motion(delta)


func _update_organic(delta: float) -> void:
	var move_state: String = _alia.get_move_state_name() if _alia != null else "GROUND"
	var axis: float = _alia.get_move_input() if _alia != null else signf(_owner.velocity.x)
	var idle: float = _alia.idle_time() if _alia != null else 0.0
	animator.update(delta, _owner.velocity, _owner.is_on_floor(), axis, move_state, idle)
	var next: String = animator.phase
	if _visual_state in ["light_1", "light_2", "light_3", "heavy", "air", "down", "block", "parry", "counter", "execute", "transform"]:
		next = _visual_state
	elif _visual_state == "dash":
		next = "dash"
	if _is_heavy_active():
		next = "heavy"
	if _alia != null and _alia.reaction.is_knockdown():
		next = AliaHitReaction.clip_for(_alia.reaction.phase)
	_update_idle(delta, next, axis)
	if idle_controller.is_playing():
		next = idle_controller.current
	if _alia != null and _alia.health != null and _alia.health.max_health > 0:
		secondary.breathing.health_ratio = float(_alia.health.current_health) / float(_alia.health.max_health)
	if next != _clip:
		# Caminar y correr comparten ciclo: se conserva el paso en curso.
		var keep: bool = _clip in ["walk", "run"] and next in ["walk", "run"]
		_clip_time = _clip_time * AliaAnimationLibrary.fps(_clip) / AliaAnimationLibrary.fps(next) if keep else 0.0
		_clip = next
	if _clip in ["walk", "run"]:
		gait.advance(delta * playback_speed, _owner.velocity.x, animator.run_speed)
		_clip_time = (gait.frames + 0.001) / AliaAnimationLibrary.fps(_clip)
	else:
		if _clip in ["idle", "idle_alt", "start"]:
			gait.reset()
		_clip_time += delta * animator.cadence(_owner.velocity.x) * playback_speed
	if not wind_override:
		secondary.wind = _sample_wind()
	if _clip == "dash" and motion_vfx != null:
		_streak_timer -= delta
		if _streak_timer <= 0.0:
			_streak_timer = 0.05
			motion_vfx.streak(_owner.global_position, _facing_sign(), body_sprite if _recovery else null)


func _update_idle(delta: float, next: String, axis: float) -> void:
	var blocker: String = ""
	_threat_timer -= delta
	if _threat_timer <= 0.0:
		_threat_timer = 0.1
		_threat_near = _scan_threats()
	for action: String in IDLE_BREAKERS:
		if Input.is_action_pressed(action):
			_input_seen = true
			break
	if _input_seen or absf(axis) > 0.05:
		blocker = "input"
	elif next == "hurt" or REACTION_CLIPS.has(next):
		blocker = "damage"
	elif not next in ["idle", "idle_alt"] or not _owner.is_on_floor():
		blocker = "state"
	elif _heavy_combat != null and (_heavy_combat.is_attacking() or _heavy_combat.is_blocking() or _heavy_combat.is_dodging()):
		blocker = "state"
	elif _threat_near:
		blocker = "threat"
	elif legacy_mode or not secondary.is_active():
		# Sin movimiento secundario estas variaciones no tienen representación.
		blocker = "disabled"
	_input_seen = false
	var was: bool = idle_controller.is_playing()
	idle_controller.update(delta * playback_speed if was else delta, blocker)
	if not was and idle_controller.is_playing():
		_feather_clock = 0.0


func _scan_threats() -> bool:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: EnemyBase = node as EnemyBase
		if enemy == null or not enemy.is_inside_tree() or enemy.is_queued_for_deletion():
			continue
		if enemy.stats != null and enemy.stats.is_dummy:
			continue
		if enemy.health != null and enemy.health.current_health <= 0:
			continue
		if enemy.global_position.distance_to(_owner.global_position) <= idle_controller.threat_radius:
			return true
	return false


func _shown_facing() -> float:
	return -_facing_sign() if _look_back else _facing_sign()


func _apply_idle_pose(facing: float) -> void:
	_look_back = false
	if not AliaIdleController.DURATIONS.has(_clip):
		return
	var t: float = fmod(_clip_time, AliaAnimationLibrary.duration(_clip)) if _manual_clip != "" else idle_controller.elapsed
	var s: Dictionary = AliaIdleController.sample(_clip, t)
	_look_back = bool(s["look_back"]) and secondary.is_active()
	var shown: float = -facing if _look_back else facing
	var hair: Vector2 = s["hair"]
	hair.x *= shown
	secondary.spring("hair").bias = hair * 0.7
	secondary.spring("hair_mid").bias = hair
	secondary.spring("hair_tip").bias = hair * 1.2
	secondary.wing_override = s["wings"]
	if body_renderer != null:
		body_renderer.posture = s["posture"]
		body_renderer.head_offset = s["head"]
		body_renderer.extra_spread = s["spread"]
	if _clip == "idle_variation_3" and _feather_clock < AliaIdleController.FEATHER_AT and t >= AliaIdleController.FEATHER_AT:
		if motion_vfx != null and secondary.is_active():
			motion_vfx.release_feathers(global_position, facing, 7)
	_feather_clock = t


func _sample_wind() -> Vector2:
	if _weather == null or not is_instance_valid(_weather):
		_weather = get_tree().get_first_node_in_group("weather_controller") as WeatherController
	if _weather == null or _weather.config == null:
		return Vector2.ZERO
	return Vector2(_weather.config.wind, 0.0)


func _render_clip(delta: float) -> void:
	var facing: float = _facing_sign()
	var manual: bool = _manual_clip != ""
	var offset: Vector2 = Vector2.ZERO
	var velocity: Vector2 = _owner.velocity if _owner != null else Vector2.ZERO
	if manual:
		var t: float = fmod(_clip_time, AliaAnimationLibrary.duration(_clip))
		offset = AliaLocomotionAnimator.sample_offset(_clip, t)
		if _clip == "heavy":
			var step: Array = AliaHeavySlashVfx.timeline_for_frames(t * AliaAnimationLibrary.fps(_clip))
			offset = AliaHeavySlashVfx.body_offset(str(step[0]), float(step[1]))
		elif AliaLightSlashVfx.hit_for(_clip) > 0:
			var lstep: Array = AliaLightSlashVfx.light_timeline(t * AliaAnimationLibrary.fps(_clip))
			offset = AliaLightSlashVfx.light_offset(AliaLightSlashVfx.hit_for(_clip), str(lstep[0]), float(lstep[1]))
		offset.x *= facing
		velocity = _preview_velocity(_clip, facing)
	else:
		if _clip == animator.phase:
			offset = animator.body_offset(facing)
		elif _is_heavy_active():
			offset = AliaHeavySlashVfx.body_offset(_heavy_combat.get_phase_name(), _heavy_combat.phase_progress())
			offset.x *= facing
		elif _is_light_active():
			offset = AliaLightSlashVfx.light_offset(_heavy_combat.get_combo_index(), _heavy_combat.get_phase_name(), _heavy_combat.phase_progress())
			offset.x *= facing
	_apply_idle_pose(facing)
	var shown: float = _shown_facing()
	_update_turn(delta, facing, velocity)
	if _facing_known:
		secondary.set_facing(shown)
	else:
		secondary.facing = shown
		_facing_known = true
	if _clip in ["walk", "run"]:
		if manual:
			var frames: float = _clip_time * AliaAnimationLibrary.fps(_clip)
			if delta > 0.0 and frames > gait.frames:
				gait.advance(delta, (frames - gait.frames) / delta / float(AliaGait.FRAMES) * AliaGait.STRIDE, animator.run_speed)
			gait.frames = frames
		secondary.gait_phase = gait.phase()
	else:
		secondary.gait_phase = -1.0
	_apply_turn_motion()
	secondary.update(delta, velocity, _clip)
	offset.x += _support_plant()
	rig.update(shown, offset, secondary)
	rig.update_hands(turn, offset, secondary)
	if body_sprite == null or not _recovery or _recovery_atlas == null:
		return
	if manual and _clip == "heavy":
		_sync_manual_heavy(facing)
	elif manual and AliaLightSlashVfx.hit_for(_clip) > 0:
		_sync_manual_light(facing, offset)
	if not manual and _is_light_active():
		_frame_index = AliaLightSlashVfx.light_pose(_heavy_combat.get_phase_name(), _heavy_combat.phase_progress(), _heavy_combat.get_combo_index())
		_current_pose = AliaAnimationLibrary.pose_at(_clip, _frame_index)
	elif not manual and _is_heavy_active():
		# El tajo pesado sigue gobernado por el progreso real del ataque.
		_frame_index = AliaHeavySlashVfx.pose_index(_heavy_combat.get_phase_name(), _heavy_combat.phase_progress())
		_current_pose = AliaAnimationLibrary.pose_at("heavy", _frame_index)
	elif not manual and _visual_state in ["heavy", "light_1", "light_3"]:
		# El tajo pesado sigue gobernado por el progreso real del ataque.
		_frame_index = 0
		_current_pose = VisualRecoveryCatalog.alia_pose_names(_visual_state)[0]
	elif not (manual and (_clip == "heavy" or AliaLightSlashVfx.hit_for(_clip) > 0)):
		_frame_index = AliaAnimationLibrary.frame_at(_clip, _clip_time, manual)
		_current_pose = AliaAnimationLibrary.pose_at(_clip, _frame_index)
		# Con respiración procedural se sostiene una pose: los cuatro dibujos de reposo tiemblan.
		if _clip in ["idle", "idle_alt"] and body_renderer != null and body_renderer.active and secondary.is_active():
			_current_pose = "idle_0"
	AliaAnimationLibrary.apply_pose(body_sprite, _recovery_atlas, _current_pose, shown)
	_apply_filter()
	if legacy_mode and body_renderer != null:
		var classic: Texture2D = AliaBodyRenderer.classic_texture(_current_pose)
		if classic != null:
			var ratio: Vector2 = body_sprite.texture.get_size() / classic.get_size()
			body_sprite.texture = classic
			body_sprite.scale *= ratio
			body_sprite.offset /= ratio
	body_sprite.position = offset
	# Inclinación provisional solo en las reacciones de daño.
	var tilt_t: float = fmod(_clip_time, AliaAnimationLibrary.duration(_clip)) if manual else _clip_time
	var tilt: Vector2 = AliaHitReaction.pose_tilt(_clip, tilt_t) if _clip == "hurt" or REACTION_CLIPS.has(_clip) else Vector2.ZERO
	body_sprite.rotation = -tilt.x * shown
	if tilt.x > 0.0:
		body_sprite.position += Vector2(roundf(tilt.x * 14.0) * shown, -roundf(tilt.y))
	if _look_back:
		# El pivote del atlas no está en los pies: al mirar atrás se mantienen en su sitio.
		var info: Dictionary = AliaAnimationLibrary.pose_data(_current_pose)
		var pivot: Array = info.get("pivot", [0.0])
		var feet: float = (float(info.get("feet_x", pivot[0])) - float(pivot[0])) * VisualRecoveryCatalog.alia_scale()
		body_sprite.position.x += roundf(feet * 2.0) * facing
	_sync_anchors(facing)
	var replaced: bool = rig.show_turn_view(turn)
	if body_renderer != null and body_renderer.active:
		body_renderer.visible = not replaced
		body_renderer.show_pose(_current_pose, shown)
		var fighting: bool = _clip == "heavy" or _clip.begins_with("light_")
		body_renderer.apply_motion(secondary, 0.5 if fighting else 1.0)


func _update_turn(delta: float, facing: float, velocity: Vector2) -> void:
	if not _turn_known:
		turn.reset(facing)
		_turn_known = true
		_anchor_key = ""
	var blocker: String = ""
	if COMBAT_CLIPS.has(_clip):
		blocker = "attack"
	elif _clip in ["hurt", "death"] or REACTION_CLIPS.has(_clip):
		blocker = "damage"
	elif _clip == "dash":
		blocker = "dash"
	elif _clip in ["jump_anticipation", "jump_impulse", "jump_rise", "jump_apex", "fall", "double_jump", "glide", "air_power"]:
		blocker = "jump"
	if facing != turn.facing:
		if blocker == "":
			turn.request(facing, velocity.x, _manual_clip != "" or secondary.breathing.variant != AliaBreathing.COMBAT)
		else:
			turn.interrupt(blocker)
			turn.reset(facing)
			turn.interrupt_reason = blocker
		_anchor_key = ""
	if blocker != "":
		turn.interrupt(blocker)
	turn.update(delta, velocity.x)


## Asentamiento escalonado tras el volteo y balanceo del paso. Solo regiones ya móviles.
func _apply_turn_motion() -> void:
	var front: SecondarySpring = secondary.spring("hair_front")
	front.bias = turn.hair_push()
	if body_renderer == null:
		return
	var g: float = minf(secondary.effective_gain(), 1.5)
	var head: float = turn.settle("head")
	var torso: float = turn.settle("shoulders")
	body_renderer.turn_head = Vector2(-1.0 * head, 0.3 * head) * g
	body_renderer.turn_torso = Vector2(-1.2 * torso, 0.6 * torso) * g
	body_renderer.turn_wings = -0.5 * turn.settle("waist")
	if _clip in ["walk", "run"] and not turn.is_turning():
		var amp: float = (1.0 if _clip == "run" else 0.6) * g
		body_renderer.turn_head = Vector2(0.0, -0.35 * cos(gait.phase())) * amp


func _sync_anchors(facing: float) -> void:
	var key: String = _current_pose + ("r" if facing > 0.0 else "l")
	if key == _anchor_key:
		return
	_anchor_key = key
	var info: Dictionary = AliaBodyRenderer.extra(_current_pose)
	if info.is_empty():
		return
	var grip: Array = info["grip"]
	var free: Array = info["free"]
	var hand: Vector2 = AliaBodyRenderer.to_world(_current_pose, grip[1], facing)
	var tip: Vector2 = AliaBodyRenderer.to_world(_current_pose, grip[3], facing)
	turn.set_rest(hand, AliaBodyRenderer.to_world(_current_pose, free[1], facing), (tip - hand).angle())
	rig.set_pose_anchors(AliaBodyRenderer.to_world(_current_pose, info["chest"]), AliaTurnController.hand_for(facing),
		AliaBodyRenderer.to_world(_current_pose, grip[0]), AliaBodyRenderer.to_world(_current_pose, free[0]))
	rig.update_hands(turn, body_sprite.position, secondary)


func _on_step(foot: int, strength: float) -> void:
	secondary.footstep(strength)
	var pose: String = AliaAnimationLibrary.pose_at("run", AliaGait.CONTACTS[foot])
	var at: Vector2 = global_position
	var point: Array = AliaBodyRenderer.extra(pose).get("foot", [])
	if _recovery and not point.is_empty():
		at.x += AliaBodyRenderer.to_world(pose, point, _facing_sign()).x
	footstep.emit(foot, at, strength)
	if CombatFeedback != null:
		CombatFeedback.play_sfx("alia_step", 0.08)
	if _manual_clip == "" and motion_vfx != null and _clip == "run":
		motion_vfx.dust(at, -_facing_sign(), 2, 0.5)


func _preview_velocity(clip: String, facing: float) -> Vector2:
	match clip:
		"walk":
			return Vector2(90.0 * facing, 0.0)
		"run", "start":
			return Vector2(148.0 * facing, 0.0)
		"dash":
			return Vector2(260.0 * facing, 0.0)
		"jump_impulse", "jump_rise", "double_jump":
			return Vector2(0.0, -200.0)
		"fall":
			return Vector2(0.0, 220.0)
	return Vector2.ZERO


func _resolve_state() -> String:
	if _owner.has_method("get_move_state_name"):
		var move := str(_owner.call("get_move_state_name"))
		if move == "DEAD":
			return "death"
		if move == "HURT":
			return "hurt"
		if move == "DASH":
			return "dash"
		if move == "GLIDE":
			return "glide"
		if move == "LAND" and _owner.is_on_floor():
			# Un ataque iniciado al aterrizar tiene prioridad sobre la pose de aterrizaje.
			var landing_combat: Node = _combat()
			if landing_combat == null or not landing_combat.has_method("is_attacking") or not bool(landing_combat.call("is_attacking")):
				return "land"
	var combat := _combat()
	if combat != null:
		if combat.has_method("is_parrying") and bool(combat.call("is_parrying")):
			return "parry"
		if combat.has_method("is_blocking") and bool(combat.call("is_blocking")):
			return "block"
		if combat.has_method("is_attacking") and bool(combat.call("is_attacking")):
			return _combat_visual(combat)
	if _land_timer > 0.0 and _owner.is_on_floor():
		return "land"
	if not _owner.is_on_floor():
		if _owner.has_method("used_double_jump") and bool(_owner.call("used_double_jump")) and _owner.velocity.y < 0.0:
			return "double_jump"
		return "jump" if _owner.velocity.y < 0.0 else "fall"
	if _owner.has_method("is_running") and bool(_owner.call("is_running")):
		return "run"
	var speed := absf(_owner.velocity.x)
	if speed > 72.0:
		return "run"
	if speed > 10.0:
		return "walk"
	if _owner.has_method("idle_time") and float(_owner.call("idle_time")) > 2.4:
		return "idle_alt"
	return "idle"


func _heavy_visual(combat: Node) -> String:
	# Respaldo para la hoja heredada de 16x32. No hay pose ascendente propia.
	var progress := 0.0
	if combat.has_method("heavy_arc_progress"):
		progress = float(combat.call("heavy_arc_progress"))
	var phase := ""
	if combat.has_method("get_phase_name"):
		phase = str(combat.call("get_phase_name"))
	if phase == "WINDUP" or progress < 0.28:
		return "heavy"
	if progress < 0.62:
		return "light_1"
	return "light_3"


func _is_light_active() -> bool:
	return _manual_clip == "" and _heavy_combat != null and _heavy_combat.is_attacking() \
		and _heavy_combat.get_attack_kind() == &"light" \
		and _visual_state in ["light_1", "light_2", "light_3"]


func _update_light_slash(delta: float) -> void:
	if light_slash == null:
		return
	light_slash.advance(delta)
	if _is_light_active():
		var ph: String = _heavy_combat.get_phase_name()
		var side: float = _facing_sign()
		if light_slash.hit != clampi(_heavy_combat.get_combo_index(), 1, 3):
			light_slash.set_hit(_heavy_combat.get_combo_index())
		if ph == "ACTIVE" and not _light_struck:
			_light_struck = true
			secondary.notify("attack_heavy" if light_slash.hit == 3 else "attack")
			if light_slash.hit == 3 and motion_vfx != null and _owner.is_on_floor():
				motion_vfx.dust(_owner.global_position, -side, 4, 0.8)
		if _recovery and body_sprite != null:
			light_slash.set_occluder(_current_pose, _recovery_atlas, body_sprite.position, side)
		light_slash.sync(ph, _heavy_combat.phase_progress(), side)
	elif light_slash.phase != "":
		light_slash.clear()


func _sync_manual_light(facing: float, offset: Vector2) -> void:
	var frames: float = fmod(_clip_time, AliaAnimationLibrary.duration(_clip)) * AliaAnimationLibrary.fps(_clip)
	var step: Array = AliaLightSlashVfx.light_timeline(frames)
	_frame_index = AliaAnimationLibrary.frame_at(_clip, _clip_time, true)
	_current_pose = AliaAnimationLibrary.pose_at(_clip, _frame_index)
	if light_slash == null:
		return
	var index: int = AliaLightSlashVfx.hit_for(_clip)
	if light_slash.hit != index:
		light_slash.set_hit(index)
	if str(step[0]) == "WINDUP" and light_slash.phase != "WINDUP":
		light_slash.begin_hit(index, facing)
	light_slash.set_occluder(_current_pose, _recovery_atlas, offset, facing)
	light_slash.sync(str(step[0]), float(step[1]), facing)


func _will_be_blocked(hurtbox: HurtboxComponent, hitbox: HitboxComponent) -> bool:
	var enemy: EnemyBase = hurtbox.get_parent() as EnemyBase
	return enemy != null and enemy.would_block(hitbox)


func _on_light_hit(hurtbox: HurtboxComponent) -> void:
	# El contraataque comparte hitbox y conserva su efecto genérico.
	if light_slash == null or hurtbox == null or not is_visible_in_tree() or _heavy_combat.get_attack_kind() != &"light":
		return
	if _will_be_blocked(hurtbox, _heavy_combat.light_hitbox):
		return
	var index: int = _heavy_combat.get_combo_index()
	if light_slash.hit != clampi(index, 1, 3):
		light_slash.set_hit(index)
	var ph: String = _heavy_combat.get_phase_name()
	var pr: float = _heavy_combat.phase_progress()
	var side: float = _facing_sign()
	if _recovery and body_sprite != null:
		var offset: Vector2 = AliaLightSlashVfx.light_offset(index, ph, pr)
		offset.x *= side
		var pose: String = AliaAnimationLibrary.pose_at(AliaLightSlashVfx.clip_for(index), AliaLightSlashVfx.light_pose(ph, pr, index))
		light_slash.set_occluder(pose, _recovery_atlas, offset, side)
	light_slash.sync(ph, pr, side)
	light_slash.impact(hurtbox.global_position)
	CombatVfx.claim_next_hit()


func _is_heavy_active() -> bool:
	return _manual_clip == "" and _heavy_combat != null and _heavy_combat.is_attacking() \
		and _heavy_combat.get_attack_kind() == &"heavy" \
		and _visual_state in ["heavy", "light_1", "light_3"]


func _update_heavy_slash(delta: float) -> void:
	if heavy_slash == null:
		return
	heavy_slash.advance(delta)
	if _is_heavy_active():
		if _heavy_combat.get_phase_name() == "ACTIVE" and not _heavy_struck:
			_heavy_struck = true
			secondary.notify("attack_heavy")
		_sync_heavy_mask(_facing_sign())
		heavy_slash.sync(_heavy_combat.get_phase_name(), _heavy_combat.phase_progress(), _facing_sign())
	elif heavy_slash.phase != "":
		heavy_slash.clear()


func _sync_manual_heavy(facing: float) -> void:
	var frames: float = fmod(_clip_time, AliaAnimationLibrary.duration(_clip)) * AliaAnimationLibrary.fps(_clip)
	var step: Array = AliaHeavySlashVfx.timeline_for_frames(frames)
	_frame_index = AliaAnimationLibrary.frame_at(_clip, _clip_time, true)
	_current_pose = AliaAnimationLibrary.pose_at(_clip, _frame_index)
	if heavy_slash != null:
		var offset: Vector2 = AliaHeavySlashVfx.body_offset(str(step[0]), float(step[1]))
		offset.x *= facing
		heavy_slash.set_occluder(_current_pose, _recovery_atlas, offset, facing)
		heavy_slash.sync(str(step[0]), float(step[1]), facing)


func _sync_heavy_mask(facing: float) -> void:
	if _recovery and body_sprite != null:
		heavy_slash.set_occluder(_current_pose, _recovery_atlas, body_sprite.position, facing)


func _on_heavy_hit(hurtbox: HurtboxComponent) -> void:
	if heavy_slash == null or hurtbox == null or not is_visible_in_tree():
		return
	if _will_be_blocked(hurtbox, _heavy_combat.heavy_hitbox):
		return
	# La señal llega antes de que la presentación vea el primer cuadro activo.
	if _heavy_combat.get_attack_kind() == &"heavy":
		if _recovery and body_sprite != null:
			var ph: String = _heavy_combat.get_phase_name()
			var pr: float = _heavy_combat.phase_progress()
			var side: float = _facing_sign()
			var offset: Vector2 = AliaHeavySlashVfx.body_offset(ph, pr)
			offset.x *= side
			heavy_slash.set_occluder(AliaAnimationLibrary.pose_at("heavy", AliaHeavySlashVfx.pose_index(ph, pr)), _recovery_atlas, offset, side)
		heavy_slash.sync(_heavy_combat.get_phase_name(), _heavy_combat.phase_progress(), _facing_sign())
	heavy_slash.impact(hurtbox.global_position)
	CombatVfx.claim_next_hit()


func _combat_visual(combat: Node) -> String:
	var kind := &""
	if combat.has_method("get_attack_kind"):
		kind = combat.call("get_attack_kind")
	match kind:
		&"light":
			var idx := 1
			if combat.has_method("get_combo_index"):
				idx = int(combat.call("get_combo_index"))
			return "light_%d" % clampi(idx, 1, 3)
		&"heavy":
			return _heavy_visual(combat)
		&"air":
			return "air"
		&"down":
			return "down"
		&"dash_attack":
			return "dash"
		&"counter":
			return "counter"
		&"execute":
			return "execute"
		_:
			return "light_1"


func _advance_recovery_frame(delta: float) -> void:
	if not _recovery:
		return
	var names := VisualRecoveryCatalog.alia_pose_names(_visual_state)
	if names.size() <= 1:
		_frame_index = 0
		return
	var step := 0.18 if _visual_state in ["idle", "idle_alt"] else 0.09
	_frame_timer += delta
	if _frame_timer >= step:
		_frame_timer = 0.0
		_frame_index = (_frame_index + 1) % names.size()


func _apply_frame(state: String) -> void:
	if body_sprite == null:
		return
	if _recovery and _recovery_atlas != null:
		var names := VisualRecoveryCatalog.alia_pose_names(state)
		_current_pose = names[_frame_index % names.size()]
		var pose := VisualRecoveryCatalog.alia_pose(_current_pose)
		VisualRecoveryCatalog.apply_pose_to_sprite(
			body_sprite,
			_recovery_atlas,
			pose,
			VisualRecoveryCatalog.alia_scale(),
			false,
			28.0
		)
		if wing_sprite != null:
			wing_sprite.visible = false
		return
	if _sheet == null:
		return
	var idx: int = int(FRAME_INDEX.get(state, 0))
	var atlas := body_sprite.texture as AtlasTexture
	if atlas == null:
		atlas = AtlasTexture.new()
		atlas.atlas = _sheet
		body_sprite.texture = atlas
	atlas.region = Rect2(idx * FRAME_W, 0, FRAME_W, FRAME_H)
	if wing_sprite != null:
		var wing_atlas := wing_sprite.texture as AtlasTexture
		if wing_atlas == null:
			wing_atlas = AtlasTexture.new()
			wing_atlas.atlas = _sheet
			wing_sprite.texture = wing_atlas
		wing_atlas.region = Rect2(int(FRAME_INDEX["wings"]) * FRAME_W, 0, FRAME_W, FRAME_H)


func _setup_sprite(sprite: Sprite2D) -> void:
	if sprite == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.z_index = 2
	sprite.modulate = Color(1, 1, 1, 1) if _recovery else Color(1.15, 1.12, 1.08, 1)


func _update_facing() -> void:
	var facing := 1.0
	if _owner != null and _owner.has_method("get_facing_sign"):
		facing = float(_owner.call("get_facing_sign"))
	for sprite in [body_sprite, wing_sprite, appearance_layer]:
		if sprite != null:
			sprite.flip_h = facing < 0.0


func _update_wings(delta: float) -> void:
	if wing_sprite == null:
		return
	if _recovery:
		wing_sprite.visible = false
		return
	var flap := 0.0
	if _visual_state in ["jump", "double_jump", "fall", "dash", "glide", "wings", "transform"]:
		flap = sin(Time.get_ticks_msec() * 0.02) * 0.12
	wing_sprite.rotation = lerpf(wing_sprite.rotation, flap, clampf(delta * 8.0, 0.0, 1.0))
	wing_sprite.visible = true
	if wing_anchor != null:
		wing_anchor.rotation = wing_sprite.rotation


func _update_secondary_motion(delta: float) -> void:
	_hair_phase += delta * 6.0
	var sway := sin(_hair_phase) * 0.08
	if _owner != null:
		sway += clampf(-_owner.velocity.x * 0.0015, -0.12, 0.12)
	if hair_anchor != null:
		hair_anchor.rotation = lerpf(hair_anchor.rotation, sway, clampf(delta * 7.0, 0.0, 1.0))
	if cloth_anchor != null:
		cloth_anchor.rotation = lerpf(cloth_anchor.rotation, sway * 0.6, clampf(delta * 5.0, 0.0, 1.0))


func _update_trail() -> void:
	if weapon_trail == null:
		return
	var combat := _combat()
	var attacking := combat != null and combat.has_method("is_attacking") and bool(combat.call("is_attacking"))
	if not attacking:
		weapon_trail.clear_points()
		_trail_points.clear()
		weapon_trail.width = 2.0
		weapon_trail.default_color = Color(0.95, 0.86, 0.55, 0.7)
		return
	var facing := 1.0
	if _owner != null and _owner.has_method("get_facing_sign"):
		facing = float(_owner.call("get_facing_sign"))
	var heavy: bool = combat.has_method("get_attack_kind") and combat.call("get_attack_kind") in [&"heavy", &"light"]
	weapon_trail.clear_points()
	if heavy:
		# Los tajos ligero y pesado tienen su propio efecto. Esta línea queda vacía.
		_trail_points.clear()
		weapon_trail.width = 2.0
		weapon_trail.z_index = 4
		return
	var tip := Vector2((22.0 if _recovery else 14.0) * facing, -28.0 if _recovery else -16.0)
	_trail_points.append(tip)
	while _trail_points.size() > 6:
		_trail_points.remove_at(0)
	weapon_trail.width = 2.0
	weapon_trail.default_color = Color(0.95, 0.86, 0.55, 0.7)
	weapon_trail.z_index = 4
	for point in _trail_points:
		weapon_trail.add_point(point)


func _on_attack_started(kind: StringName) -> void:
	turn.interrupt("attack")
	idle_controller.interrupt("state")
	secondary.breathing.notify_combat()
	_heavy_struck = false
	if kind == &"heavy" and heavy_slash != null:
		# Sin estallido genérico al pulsar: las chispas llegan solo con el impacto.
		heavy_slash.begin(_facing_sign())
		return
	if kind == &"light" and light_slash != null and _heavy_combat != null:
		light_slash.begin_hit(_heavy_combat.get_combo_index(), _facing_sign())
		_light_struck = false
		return
	secondary.notify("attack")
	_burst_feathers(3)
	# El impacto se dibuja solo cuando hay contacto real.
	if CombatVfx != null and kind == &"down":
		CombatVfx.spawn_down_wave(global_position)


func _on_attack_started_sfx(_kind: StringName) -> void:
	if CombatFeedback != null:
		CombatFeedback.play_sfx("alia_swing", 0.05)


func _on_attack_finished(_kind: StringName) -> void:
	if heavy_slash != null:
		heavy_slash.clear()
	if light_slash != null:
		light_slash.clear()
	if weapon_trail != null:
		weapon_trail.clear_points()


func _on_form_changed(_form_id: StringName) -> void:
	_visual_state = "transform"


func _burst_feathers(amount: int) -> void:
	if feathers == null:
		return
	if not SettingsManager.is_particles_enabled():
		return
	feathers.amount = maxi(1, int(float(amount) * SettingsManager.vfx_scale()))
	feathers.restart()
	feathers.emitting = true


func _apply_appearance() -> void:
	if appearance_layer == null:
		return
	if _recovery:
		appearance_layer.visible = false
		if body_sprite != null:
			match appearance:
				Appearance.EXPIACION:
					body_sprite.modulate = Color(1.05, 0.98, 0.82, 1)
				Appearance.CONDENA:
					body_sprite.modulate = Color(1.05, 0.78, 0.82, 1)
				_:
					body_sprite.modulate = Color(1, 1, 1, 1)
		return
	match appearance:
		Appearance.EXPIACION:
			var exp_path := "res://assets/provisional/v012/sprites/alia_expiacion_tint_provisional.png"
			if not ResourceLoader.exists(exp_path):
				exp_path = "res://assets/provisional/v011/sprites/alia_expiacion_tint_provisional.png"
			appearance_layer.texture = load(exp_path)
			appearance_layer.modulate = Color(1, 1, 1, 0.85)
			appearance_layer.visible = true
		Appearance.CONDENA:
			var con_path := "res://assets/provisional/v012/sprites/alia_condena_tint_provisional.png"
			if not ResourceLoader.exists(con_path):
				con_path = "res://assets/provisional/v011/sprites/alia_condena_tint_provisional.png"
			appearance_layer.texture = load(con_path)
			appearance_layer.modulate = Color(1, 1, 1, 0.9)
			appearance_layer.visible = true
		_:
			appearance_layer.visible = false
	if body_sprite != null:
		match appearance:
			Appearance.EXPIACION:
				body_sprite.modulate = Color(1.05, 0.98, 0.82, 1)
			Appearance.CONDENA:
				body_sprite.modulate = Color(1.05, 0.78, 0.82, 1)
			_:
				body_sprite.modulate = Color(1.15, 1.12, 1.08, 1)


func _combat() -> Node:
	if _owner == null:
		return null
	return _owner.get_node_or_null("AliaCombat")
