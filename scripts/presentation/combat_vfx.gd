extends Node

## VFX de combate reutilizables. V0.1.2: parry, ejecución, onda descendente y partículas celestiales.

const SPARK_TEX := "res://assets/provisional/v012/particles/spark_provisional.png"
const SPARK_FALLBACK := "res://assets/provisional/v011/particles/spark_provisional.png"
const SOUL_TEX := "res://assets/provisional/v011/sprites/soul_wisp_provisional.png"
const FEATHER_TEX := "res://assets/provisional/v011/particles/feather_provisional.png"
const CELESTIAL_TEX := "res://assets/provisional/v012/particles/celestial_mote_provisional.png"
const DARK_TEX := "res://assets/provisional/v012/particles/dark_impact_provisional.png"
const PARRY_TEX := "res://assets/provisional/v012/particles/parry_flash_provisional.png"

var _host: Node2D
var _claimed_hit: bool = false
var _fx_host: Node2D
## Registro de efectos emitidos, para depuración y pruebas.
var impact_counts: Dictionary = {}
var numbers_shown: Array[int] = []
var last_impact_at: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.combat_impact.connect(_on_impact)
	EventBus.combat_blocked.connect(_on_block)
	EventBus.combat_parried.connect(_on_parry)
	EventBus.combat_countered.connect(_on_counter)
	EventBus.combat_executed.connect(_on_execute)
	EventBus.combat_down_slam.connect(_on_down_slam)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.enemy_vanished.connect(_on_enemy_vanished)
	EventBus.soul_collected.connect(_on_soul_collected)


func _ensure_host() -> Node2D:
	if _host != null and is_instance_valid(_host):
		return _host
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var existing := scene.get_node_or_null("CombatVfxHost") as Node2D
	if existing != null:
		_host = existing
		return _host
	_host = Node2D.new()
	_host.name = "CombatVfxHost"
	_host.z_index = 18
	scene.add_child(_host)
	return _host


func spawn_impact(world_pos: Vector2, color: Color = Color(1.0, 0.82, 0.45, 1.0)) -> void:
	_burst(world_pos, color, 10, 0.28, _spark_path())


func spawn_block(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.7, 0.82, 0.95, 1.0), 8, 0.22)
	_shockwave(world_pos, Color(0.75, 0.85, 1.0, 0.7 * SettingsManager.flash_scale()))


func spawn_parry(world_pos: Vector2) -> void:
	_burst(world_pos, Color(1.0, 0.96, 0.75, 1.0), 16, 0.28, PARRY_TEX)
	_flash(world_pos, Color(1.0, 0.95, 0.7, 0.85 * SettingsManager.flash_scale()))
	_shockwave(world_pos, Color(1.0, 0.92, 0.55, 0.8))


func spawn_counter(world_pos: Vector2) -> void:
	_burst(world_pos, Color(1.0, 0.92, 0.55, 1.0), 14, 0.32)
	_shockwave(world_pos, Color(1.0, 0.9, 0.4, 0.8))


func spawn_execute(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.95, 0.82, 0.45, 1.0), 18, 0.4, CELESTIAL_TEX)
	_burst(world_pos, Color(0.45, 0.12, 0.2, 1.0), 10, 0.36, DARK_TEX)
	_shockwave(world_pos, Color(0.95, 0.8, 0.4, 0.85 * SettingsManager.flash_scale()))


func spawn_down_wave(world_pos: Vector2) -> void:
	_shockwave(world_pos + Vector2(0, 8), Color(0.85, 0.75, 1.0, 0.75 * SettingsManager.flash_scale()))
	_burst(world_pos + Vector2(0, 10), Color(0.7, 0.62, 0.95, 1.0), 12, 0.3)
	_feathers(world_pos, 6)


func spawn_hurt(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.85, 0.2, 0.25, 1.0), 8, 0.24, DARK_TEX)


func spawn_vanish(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.55, 0.82, 0.95, 1.0), 16, 0.45, SOUL_TEX)
	_shockwave(world_pos, Color(0.5, 0.75, 0.9, 0.65))


func spawn_souls(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.6, 0.88, 1.0, 1.0), 8, 0.5, SOUL_TEX)


func spawn_celestial(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.75, 0.88, 1.0, 1.0), 10, 0.4, CELESTIAL_TEX)


## La presentación de un ataque dibuja su propio impacto y omite el genérico.
## Se llama desde HitboxComponent.hit_hurtbox, que precede a combat_hit_landed.
func claim_next_hit() -> void:
	_claimed_hit = true


func impact_count(kind: String) -> int:
	return int(impact_counts.get(kind, 0))


func reset_impact_log() -> void:
	impact_counts.clear()
	numbers_shown.clear()


func _on_impact(target: Node2D, hitbox: HitboxComponent, outcome: StringName, amount: int, at: Vector2) -> void:
	var claimed: bool = _claimed_hit
	_claimed_hit = false
	var by_player: bool = hitbox.team == &"player"
	var dir: float = signf(hitbox.knockback_x) if hitbox.knockback_x != 0.0 else (1.0 if target.global_position.x >= hitbox.global_position.x else -1.0)
	# El cuerpo físico es más bajo que el dibujo: el efecto sube a la altura del torso.
	var point: Vector2 = Vector2(at.x, minf(at.y, target.global_position.y - 26.0))
	last_impact_at = point
	match outcome:
		&"evaded":
			var alia: AliaMarker = target as AliaMarker
			if alia != null and alia.get_move_state_name() == "DASH":
				_effect("evade", point, Color(0.7, 0.85, 1.0), dir)
				CombatFeedback.play_sfx("evade")
			return
		&"parried":
			return
		&"blocked":
			_effect("block", point, Color(0.65, 0.82, 1.0), -dir)
			if by_player:
				CombatFeedback.play_sfx("block")
				CombatFeedback.request_hitstop(hitbox.hitstop_sec * 0.5)
			elif amount > 0:
				_number(amount, point, Color(0.7, 0.8, 0.95), dir, 1.0)
			return
	var heavy: bool = hitbox.knockdown or hitbox.attack_kind in [&"heavy", &"counter", &"down", &"execute"]
	var strength: float = 1.4 if heavy else 1.0
	if by_player:
		_effect("hit", point, Color(1.0, 0.82, 0.5), dir, strength)
		_number(amount, point + Vector2(0, -22), Color(1.0, 0.85, 0.45) if heavy else Color(1.0, 0.97, 0.9), dir, strength)
		CombatFeedback.play_sfx("hit_heavy" if heavy else "hit_light")
		if not claimed:
			spawn_impact(point)
			spawn_celestial(point + Vector2(0, -6))
	else:
		_effect("hurt", point, Color(1.0, 0.35, 0.35), dir, strength)
		_number(amount, point + Vector2(0, -30), Color(1.0, 0.45, 0.45), dir, strength)
		CombatFeedback.play_sfx("hurt")
		CombatFeedback.request_camera_shake(3.0 if heavy else 1.5, 0.15)


func _effect(kind: String, at: Vector2, color: Color, dir: float = 1.0, strength: float = 1.0) -> ImpactFeedback:
	impact_counts[kind] = impact_count(kind) + 1
	var host: Node2D = _ensure_host()
	if host == null:
		return null
	if _fx_host == null or not is_instance_valid(_fx_host) or _fx_host.get_parent() != host.get_parent():
		_fx_host = Node2D.new()
		_fx_host.name = "ImpactFeedbackHost"
		_fx_host.z_index = 20
		host.get_parent().add_child(_fx_host)
	if _fx_host.get_child_count() > 32:
		return null
	var fx: ImpactFeedback = ImpactFeedback.new()
	fx.kind = kind
	fx.color = color
	fx.direction = dir
	fx.strength = strength
	fx.position = at
	if kind == "number":
		fx.life = 0.7
	_fx_host.add_child(fx)
	return fx


func _number(amount: int, at: Vector2, color: Color, dir: float, strength: float) -> void:
	if not SettingsManager.show_damage_numbers or amount <= 0:
		return
	numbers_shown.append(amount)
	if numbers_shown.size() > 32:
		numbers_shown.pop_front()
	var fx: ImpactFeedback = _effect("number", at, color, dir, strength)
	if fx != null:
		fx.text = str(amount)


func _on_block(world_pos: Vector2) -> void:
	spawn_block(world_pos + Vector2(0, -24))
	CombatFeedback.play_sfx("block")


func _on_parry(world_pos: Vector2) -> void:
	spawn_parry(world_pos + Vector2(0, -24))
	impact_counts["parry"] = impact_count("parry") + 1
	CombatFeedback.play_sfx("parry", 0.0)


func _on_counter(world_pos: Vector2) -> void:
	spawn_counter(world_pos)


func _on_execute(world_pos: Vector2) -> void:
	spawn_execute(world_pos + Vector2(0, -24))
	CombatFeedback.play_sfx("hit_heavy")


func _on_down_slam(world_pos: Vector2) -> void:
	spawn_down_wave(world_pos)


func _on_player_damaged(_amount: int, _health: int) -> void:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player != null:
		spawn_hurt(player.global_position + Vector2(0, -26))


func _on_enemy_vanished(world_pos: Vector2) -> void:
	spawn_vanish(world_pos + Vector2(0, -20))
	CombatFeedback.play_sfx("kill")


func _on_soul_collected(_amount: int) -> void:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player != null:
		spawn_souls(player.global_position + Vector2(0, -20))


func _spark_path() -> String:
	if ResourceLoader.exists(SPARK_TEX):
		return SPARK_TEX
	return SPARK_FALLBACK


const MAX_ACTIVE_BURSTS: int = 18


func _burst(world_pos: Vector2, color: Color, amount: int, lifetime: float, texture_path: String = SPARK_TEX) -> void:
	var host := _ensure_host()
	if host == null:
		return
	if host.get_child_count() >= MAX_ACTIVE_BURSTS:
		return
	var scale := SettingsManager.vfx_scale()
	if not SettingsManager.is_particles_enabled():
		scale *= 0.35
	var particles := GPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = maxi(1, int(float(amount) * maxf(scale, 0.25)))
	particles.lifetime = lifetime
	particles.global_position = world_pos
	var tex := texture_path
	if not ResourceLoader.exists(tex):
		tex = _spark_path()
	if ResourceLoader.exists(tex):
		particles.texture = load(tex)
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 28.0
	mat.initial_velocity_max = 70.0
	mat.gravity = Vector3(0, 40, 0)
	mat.scale_min = 1.0
	mat.scale_max = 2.0
	mat.color = color
	particles.process_material = mat
	host.add_child(particles)
	particles.emitting = true
	get_tree().create_timer(lifetime + 0.15).timeout.connect(particles.queue_free)


func _feathers(world_pos: Vector2, amount: int) -> void:
	_burst(world_pos, Color(0.92, 0.86, 0.7, 1.0), amount, 0.45, FEATHER_TEX)


func _shockwave(world_pos: Vector2, color: Color) -> void:
	color.a *= maxf(SettingsManager.flash_scale(), 0.5)
	_effect("ring", world_pos, color)


func _flash(world_pos: Vector2, color: Color) -> void:
	if SettingsManager.reduce_flashes:
		return
	var fx: ImpactFeedback = _effect("flash", world_pos, color)
	if fx != null:
		fx.life = 0.12
